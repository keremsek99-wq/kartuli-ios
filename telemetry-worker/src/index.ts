import { readLimited } from "./body.ts";
import { WindowLimiter } from "./limit.ts";
import { bearerToken, tokenMatches } from "./token.ts";
import { MAX_BODY_BYTES, parseBatch, validEnv, validVersion, type IngestEvent } from "./validate.ts";

/**
 * SUMMARY_TOKEN is set with `wrangler secret put SUMMARY_TOKEN`.
 * Wrangler types only see bindings declared in wrangler.toml, so the secret is added here.
 */
type FunnelEnv = Env & { SUMMARY_TOKEN?: string };

const limiter = new WindowLimiter(120, 60_000);

const INSERT = `INSERT INTO counts (name, version, region, lang, env, day, lesson, source, n)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1)
ON CONFLICT (name, version, region, lang, env, day, lesson, source)
DO UPDATE SET n = n + 1`;

export default {
  async fetch(request, env): Promise<Response> {
    const url = new URL(request.url);
    try {
      if (request.method === "POST" && url.pathname === "/e") return await ingest(request, env);
      if (request.method === "GET" && url.pathname === "/summary") return await summary(request, env, url);
      if (request.method === "GET" && url.pathname === "/health") return json({ ok: true });
      return new Response(null, { status: 404, headers: { "cache-control": "no-store" } });
    } catch (error) {
      console.log(JSON.stringify({ msg: "failed", name: error instanceof Error ? error.name : "Error" }));
      return json({ error: "unavailable" }, 500);
    }
  },
} satisfies ExportedHandler<FunnelEnv>;

async function ingest(request: Request, env: FunnelEnv): Promise<Response> {
  const key = await clientKey(request);
  if (!limiter.allow(key, Date.now())) {
    return json({ error: "rate_limited" }, 429, { "retry-after": "60" });
  }
  const type = request.headers.get("content-type") ?? "";
  if (!type.toLowerCase().startsWith("application/json")) return json({ error: "invalid" }, 400);

  const bytes = await readLimited(request.body, MAX_BODY_BYTES);
  if (!bytes) return json({ error: "invalid" }, 413);

  let payload: unknown;
  try {
    payload = JSON.parse(new TextDecoder().decode(bytes));
  } catch {
    return json({ error: "invalid" }, 400);
  }
  const parsed = parseBatch(payload);
  if (!parsed.ok) return json({ error: "invalid" }, 400);
  if (parsed.events.length === 0) return json({ accepted: 0 });

  const statement = env.DB.prepare(INSERT);
  await env.DB.batch(parsed.events.map((event) => bind(statement, event)));
  console.log(JSON.stringify({ msg: "ingest", accepted: parsed.events.length }));
  return json({ accepted: parsed.events.length });
}

function bind(statement: D1PreparedStatement, event: IngestEvent): D1PreparedStatement {
  return statement.bind(
    event.name,
    event.version,
    event.region,
    event.lang,
    event.env,
    event.day,
    event.lesson,
    event.source,
  );
}

async function summary(request: Request, env: FunnelEnv, url: URL): Promise<Response> {
  const secret = env.SUMMARY_TOKEN ?? "";
  if (secret.length === 0) return json({ error: "unavailable" }, 503);
  const provided = bearerToken(request.headers.get("Authorization"));
  if (!provided || !(await tokenMatches(provided, secret))) return json({ error: "unauthorized" }, 401);

  const envFilter = url.searchParams.get("env") ?? "";
  const version = url.searchParams.get("version") ?? "";
  if ((envFilter !== "" && !validEnv(envFilter)) || (version !== "" && !validVersion(version))) {
    return json({ error: "invalid" }, 400);
  }
  const detail = url.searchParams.get("detail") === "1";
  if (detail) {
    const { results } = await env.DB.prepare(
      `SELECT name, version, region, lang, env, day, lesson, source, n
       FROM counts
       WHERE (? = '' OR env = ?) AND (? = '' OR version = ?)
       ORDER BY day, name, lesson, source
       LIMIT 2000`,
    ).bind(envFilter, envFilter, version, version).all<DetailRow>();
    return json({
      rows: results.map((row) => ({
        ...present(row),
        version: row.version,
        region: row.region,
        lang: row.lang,
        day: row.day,
      })),
    });
  }
  const { results } = await env.DB.prepare(
    `SELECT name, lesson, source, env, SUM(n) AS n
     FROM counts
     WHERE (? = '' OR env = ?) AND (? = '' OR version = ?)
     GROUP BY name, lesson, source, env
     ORDER BY name, lesson, source, env`,
  ).bind(envFilter, envFilter, version, version).all<FunnelRow>();
  return json({ funnel: results.map(present) });
}

type FunnelRow = { name: string; lesson: number; source: string; env: string; n: number };
type DetailRow = FunnelRow & { version: string; region: string; lang: string; day: string };

function present(row: FunnelRow): Record<string, string | number> {
  const item: Record<string, string | number> = { name: row.name, env: row.env, n: row.n };
  if (row.lesson > 0) item.lesson = row.lesson;
  if (row.source !== "") item.source = row.source;
  return item;
}

async function clientKey(request: Request): Promise<string> {
  const ip = request.headers.get("CF-Connecting-IP") ?? "unknown";
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(ip));
  return [...new Uint8Array(digest)].slice(0, 8).map((byte) => byte.toString(16).padStart(2, "0")).join("");
}

function json(body: unknown, status = 200, extra: Record<string, string> = {}): Response {
  return Response.json(body, { status, headers: { "cache-control": "no-store", ...extra } });
}
