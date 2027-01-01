/** Keep in step with FunnelEvent.allowedNames in KartuliKit/Sources/KartuliKit/Funnel.swift. */
export const EVENT_NAMES = [
  "first_launch",
  "app_open",
  "onboarding_done",
  "lesson_completed",
  "free_limit_reached",
  "paywall_shown",
  "buy_tapped",
  "purchase_success",
  "purchase_failed",
  "purchase_cancelled",
  "name_card_created",
  "name_card_shared",
  "restore_tapped",
  "restore_success",
  "lesson_step",
  "onboarding_step",
  "reason_picked",
  "purchase_pending",
  "purchase_error",
  "storefront_note",
  "returned",
] as const;

export const SOURCES = ["lesson", "phrase", "sign", "profile", "plan", "say", "limit"] as const;
/** Keep in step with FunnelStep in Funnel.swift: a step of a free lesson, by kind and round, or a step a lesson has once. */
export const STEP = /^(?:(?:meet|read|find|spell|match|extra)[1-9]|warmup|retry|ear|trace|win)$/;
/** lesson_step is sent for the free lessons only. */
export const STEP_LESSON_MAX = 3;
/** Keep in step with FunnelOnboarding in Funnel.swift: the onboarding screens before lesson 1. */
export const ONBOARDING = ["welcome", "name"] as const;
/** Keep in step with FunnelReason in Funnel.swift: the plan's reasons, or "unchosen" when the default was kept. */
export const REASONS = ["family", "travel", "roots", "script", "unchosen"] as const;
/** Keep in step with FunnelPurchaseError in Funnel.swift: what kind of failure a purchase_failed was. */
export const PURCHASE_ERRORS = ["verification", "network", "not_allowed", "unavailable", "system", "other"] as const;
/** Keep in step with StorefrontNote.all in KartuliKit: storefronts whose paywall shows a note (1.1.2). */
export const STOREFRONT_NOTES = ["rus"] as const;
/** Keep in step with FunnelReturn in Funnel.swift: UTC days since the first launch (1.1.2). */
export const RETURNS = ["d1", "d2_7"] as const;
export const ENVS = ["appstore", "testflight", "debug"] as const;

export const MAX_EVENTS = 20;
export const MAX_BODY_BYTES = 8192;
export const LESSON_MIN = 1;
export const LESSON_MAX = 64;

const NAMES = new Set<string>(EVENT_NAMES);
const SOURCE_SET = new Set<string>(SOURCES);
const ENV_SET = new Set<string>(ENVS);
const ONBOARDING_SET = new Set<string>(ONBOARDING);
const REASON_SET = new Set<string>(REASONS);
const PURCHASE_ERROR_SET = new Set<string>(PURCHASE_ERRORS);
const STOREFRONT_NOTE_SET = new Set<string>(STOREFRONT_NOTES);
const RETURN_SET = new Set<string>(RETURNS);
const VERSION = /^[0-9A-Za-z._-]{1,20}$/;
const REGION = /^[A-Z]{2}$/;
const LANG = /^[a-z]{2,3}$/;

export type IngestEvent = {
  name: string;
  version: string;
  region: string;
  lang: string;
  env: string;
  day: string;
  /** 0 when this event has no lesson. */
  lesson: number;
  /** Empty when this event has no paywall source; for lesson_step, the step ("meet1", "win"). */
  source: string;
};

export type ParseResult = { ok: true; events: IngestEvent[] } | { ok: false };

export function parseBatch(value: unknown): ParseResult {
  if (!isRecord(value) || !Array.isArray(value.events) || value.events.length > MAX_EVENTS) {
    return { ok: false };
  }
  const events: IngestEvent[] = [];
  for (const item of value.events) {
    const parsed = parseEvent(item);
    if (parsed) events.push(parsed);
  }
  return { ok: true, events };
}

export function validEnv(value: string): boolean {
  return ENV_SET.has(value);
}

export function validVersion(value: string): boolean {
  return VERSION.test(value);
}

function parseEvent(value: unknown): IngestEvent | null {
  if (!isRecord(value)) return null;
  const name = value.name;
  const version = value.version;
  const region = value.region;
  const lang = value.lang;
  const env = value.env;
  const day = value.day;
  if (typeof name !== "string" || !NAMES.has(name)) return null;
  if (typeof version !== "string" || !VERSION.test(version)) return null;
  if (typeof region !== "string" || !REGION.test(region)) return null;
  if (typeof lang !== "string" || !LANG.test(lang)) return null;
  if (typeof env !== "string" || !ENV_SET.has(env)) return null;
  if (typeof day !== "string" || !isDay(day)) return null;

  const lessonPresent = "lesson" in value;
  const sourcePresent = "source" in value;
  if (name === "lesson_completed") {
    if (!lessonPresent || sourcePresent) return null;
    const lesson = value.lesson;
    if (typeof lesson !== "number" || !Number.isInteger(lesson) || lesson < LESSON_MIN || lesson > LESSON_MAX) {
      return null;
    }
    return { name, version, region, lang, env, day, lesson, source: "" };
  }
  if (name === "lesson_step") {
    if (!lessonPresent || !sourcePresent) return null;
    const lesson = value.lesson;
    const source = value.source;
    if (typeof lesson !== "number" || !Number.isInteger(lesson) || lesson < LESSON_MIN || lesson > STEP_LESSON_MAX) {
      return null;
    }
    if (typeof source !== "string" || !STEP.test(source)) return null;
    return { name, version, region, lang, env, day, lesson, source };
  }
  const sourceOnly: Record<string, Set<string>> = {
    onboarding_step: ONBOARDING_SET,
    reason_picked: REASON_SET,
    purchase_error: PURCHASE_ERROR_SET,
    storefront_note: STOREFRONT_NOTE_SET,
    returned: RETURN_SET,
  };
  if (Object.hasOwn(sourceOnly, name)) {
    if (lessonPresent || !sourcePresent) return null;
    const source = value.source;
    const allowed = sourceOnly[name];
    if (typeof source !== "string" || !allowed.has(source)) return null;
    return { name, version, region, lang, env, day, lesson: 0, source };
  }
  if (name === "paywall_shown") {
    if (lessonPresent || !sourcePresent) return null;
    const source = value.source;
    if (typeof source !== "string" || !SOURCE_SET.has(source)) return null;
    return { name, version, region, lang, env, day, lesson: 0, source };
  }
  if (lessonPresent || sourcePresent) return null;
  return { name, version, region, lang, env, day, lesson: 0, source: "" };
}

export function isDay(value: string): boolean {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const [year, month, day] = value.split("-").map(Number);
  if (year < 2024 || year > 2100) return false;
  const date = new Date(Date.UTC(year, month - 1, day));
  return date.getUTCFullYear() === year && date.getUTCMonth() === month - 1 && date.getUTCDate() === day;
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
