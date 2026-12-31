import assert from "node:assert/strict";
import test from "node:test";
import { readLimited } from "../src/body.ts";
import { WindowLimiter } from "../src/limit.ts";
import { bearerToken, tokenMatches } from "../src/token.ts";
import { EVENT_NAMES, MAX_EVENTS, parseBatch } from "../src/validate.ts";

const base = {
  version: "1.0.7",
  region: "US",
  lang: "en",
  env: "appstore",
  day: "2026-12-14",
};

test("the allow-list is the funnel events and nothing else", () => {
  assert.deepEqual(EVENT_NAMES, [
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
  ]);
});

test("a return keeps only its window (1.1.2)", () => {
  const next = { ...base, version: "1.1.2", name: "returned" };
  const parsed = parseBatch({
    events: [
      { ...next, source: "d1" },
      { ...next, source: "d2_7" },
      { ...next, source: "d30" },
      { ...next },
      { ...next, source: "d1", lesson: 1 },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events.map((event) => [event.source, event.lesson]), [["d1", 0], ["d2_7", 0]]);
});

test("the storefront note keeps only its storefront (1.1.2)", () => {
  const parsed = parseBatch({
    events: [
      { ...base, version: "1.1.2", region: "RU", lang: "ru", name: "storefront_note", source: "rus" },
      { ...base, version: "1.1.2", name: "storefront_note", source: "usa" },
      { ...base, version: "1.1.2", name: "storefront_note", source: "RUS" },
      { ...base, version: "1.1.2", name: "storefront_note" },
      { ...base, version: "1.1.2", name: "storefront_note", source: "rus", lesson: 4 },
      { ...base, version: "1.1.2", name: "storefront_note", source: "constructor" },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events, [
    { ...base, version: "1.1.2", region: "RU", lang: "ru", name: "storefront_note", lesson: 0, source: "rus" },
  ]);
});

test("name cards carry no lesson or source, so never a name", () => {
  const made = { ...base, version: "1.1.3", name: "name_card_created" };
  const shared = { ...made, name: "name_card_shared" };
  const parsed = parseBatch({ events: [made, shared, { ...made, source: "Nino" }, { ...shared, source: "video" }, { ...made, lesson: 1 }] });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events, [{ ...made, lesson: 0, source: "" }, { ...shared, lesson: 0, source: "" }]);
});

test("purchase outcomes: pending has nothing extra, an error keeps only its kind", () => {
  const parsed = parseBatch({
    events: [
      { ...base, version: "1.1.2", name: "purchase_pending" },
      { ...base, version: "1.1.2", name: "purchase_error", source: "network" },
      { ...base, version: "1.1.2", name: "purchase_error", source: "not_allowed" },
      { ...base, version: "1.1.2", name: "purchase_failed" },
      { ...base, version: "1.1.2", name: "purchase_error", source: "card_declined" },
      { ...base, version: "1.1.2", name: "purchase_error" },
      { ...base, version: "1.1.2", name: "purchase_error", source: "system", lesson: 1 },
      { ...base, version: "1.1.2", name: "purchase_pending", source: "network" },
      { ...base, version: "1.1.2", name: "purchase_failed", source: "network" },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events, [
    { ...base, version: "1.1.2", name: "purchase_pending", lesson: 0, source: "" },
    { ...base, version: "1.1.2", name: "purchase_error", lesson: 0, source: "network" },
    { ...base, version: "1.1.2", name: "purchase_error", lesson: 0, source: "not_allowed" },
    { ...base, version: "1.1.2", name: "purchase_failed", lesson: 0, source: "" },
  ]);
});

test("onboarding screens and the plan reason keep only their source (1.1.2)", () => {
  const parsed = parseBatch({
    events: [
      { ...base, version: "1.1.2", name: "onboarding_step", source: "welcome" },
      { ...base, version: "1.1.2", name: "onboarding_step", source: "name" },
      { ...base, version: "1.1.2", name: "reason_picked", source: "roots" },
      { ...base, version: "1.1.2", name: "reason_picked", source: "unchosen" },
      { ...base, version: "1.1.2", name: "onboarding_step", source: "why" },
      { ...base, version: "1.1.2", name: "onboarding_step" },
      { ...base, version: "1.1.2", name: "onboarding_step", lesson: 1, source: "name" },
      { ...base, version: "1.1.2", name: "reason_picked", source: "welcome" },
      { ...base, version: "1.1.2", name: "reason_picked", source: "travel", lesson: 2 },
      { ...base, version: "1.1.2", name: "onboarding_done", source: "travel" },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events, [
    { ...base, version: "1.1.2", name: "onboarding_step", lesson: 0, source: "welcome" },
    { ...base, version: "1.1.2", name: "onboarding_step", lesson: 0, source: "name" },
    { ...base, version: "1.1.2", name: "reason_picked", lesson: 0, source: "roots" },
    { ...base, version: "1.1.2", name: "reason_picked", lesson: 0, source: "unchosen" },
  ]);
});

test("a lesson and a paywall keep only their own dimensions", () => {
  const parsed = parseBatch({
    events: [
      { ...base, name: "lesson_completed", lesson: 3, deviceId: "nope", idfa: "nope" },
      { ...base, name: "paywall_shown", source: "lesson", user: "nope" },
      { ...base, name: "buy_tapped" },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events, [
    { ...base, name: "lesson_completed", lesson: 3, source: "" },
    { ...base, name: "paywall_shown", lesson: 0, source: "lesson" },
    { ...base, name: "buy_tapped", lesson: 0, source: "" },
  ]);
  assert.equal(JSON.stringify(parsed.events).includes("deviceId"), false);
  assert.equal(JSON.stringify(parsed.events).includes("idfa"), false);
});

test("the plan after lesson 1 and Say it today are paywall sources (1.0.9)", () => {
  const parsed = parseBatch({
    events: [
      { ...base, version: "1.0.9", name: "paywall_shown", source: "plan" },
      { ...base, version: "1.0.9", name: "paywall_shown", source: "say" },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events.map((event) => event.source), ["plan", "say"]);
});

test("steps of the free lessons keep their lesson and step (1.1.1)", () => {
  const parsed = parseBatch({
    events: [
      { ...base, version: "1.1.1", name: "lesson_step", lesson: 1, source: "meet1" },
      { ...base, version: "1.1.1", name: "lesson_step", lesson: 3, source: "win" },
      { ...base, version: "1.1.1", name: "lesson_step", lesson: 4, source: "meet1" },
      { ...base, version: "1.1.1", name: "lesson_step", lesson: 1, source: "meet10" },
      { ...base, version: "1.1.1", name: "lesson_step", lesson: 1, source: "lesson" },
      { ...base, version: "1.1.1", name: "lesson_step", lesson: 1 },
      { ...base, version: "1.1.1", name: "lesson_step", source: "win" },
      { ...base, version: "1.1.1", name: "paywall_shown", source: "limit" },
      { ...base, version: "1.1.1", name: "paywall_shown", source: "meet1" },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events, [
    { ...base, version: "1.1.1", name: "lesson_step", lesson: 1, source: "meet1" },
    { ...base, version: "1.1.1", name: "lesson_step", lesson: 3, source: "win" },
    { ...base, version: "1.1.1", name: "paywall_shown", lesson: 0, source: "limit" },
  ]);
});

test("invalid events are skipped and a broken batch is refused", () => {
  const parsed = parseBatch({
    events: [
      { ...base, name: "screen_view" },
      { ...base, name: "lesson_completed", lesson: 0 },
      { ...base, name: "lesson_completed", lesson: 65 },
      { ...base, name: "lesson_completed", lesson: 1.5 },
      { ...base, name: "lesson_completed", lesson: 2, source: "lesson" },
      { ...base, name: "paywall_shown", source: "email" },
      { ...base, name: "paywall_shown", source: "profile", lesson: 4 },
      { ...base, name: "buy_tapped", lesson: 1 },
      { ...base, name: "app_open", env: "sandbox" },
      { ...base, name: "app_open", region: "USA" },
      { ...base, name: "app_open", lang: "english" },
      { ...base, name: "app_open", day: "2026-02-31" },
      { ...base, name: "app_open", version: "1.0.7 (1)" },
      { ...base, name: "free_limit_reached" },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events.map((event) => event.name), ["free_limit_reached"]);

  assert.deepEqual(parseBatch(null), { ok: false });
  assert.deepEqual(parseBatch({ events: "nope" }), { ok: false });
  assert.equal(parseBatch({ events: Array.from({ length: MAX_EVENTS + 1 }, () => ({ ...base, name: "app_open" })) }).ok, false);
  const empty = parseBatch({ events: [] });
  assert.equal(empty.ok, true);
  if (empty.ok) assert.deepEqual(empty.events, []);
});

test("testflight and debug are accepted and can be filtered later by env", () => {
  const parsed = parseBatch({
    events: [
      { ...base, name: "first_launch", env: "testflight" },
      { ...base, name: "first_launch", env: "debug" },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events.map((event) => event.env), ["testflight", "debug"]);
});

test("the rate limit is per key and resets with the window", () => {
  const limiter = new WindowLimiter(2, 1000);
  assert.equal(limiter.allow("a", 0), true);
  assert.equal(limiter.allow("a", 10), true);
  assert.equal(limiter.allow("a", 20), false);
  assert.equal(limiter.allow("b", 20), true);
  assert.equal(limiter.allow("a", 1000), true);
});

test("the bearer token matches without accepting a prefix or an empty secret", async () => {
  assert.equal(bearerToken("Bearer secret-value"), "secret-value");
  assert.equal(bearerToken("Basic secret-value"), null);
  assert.equal(bearerToken(null), null);
  assert.equal(await tokenMatches("secret-value", "secret-value"), true);
  assert.equal(await tokenMatches("secret-value", "secret-other"), false);
  assert.equal(await tokenMatches("secret", ""), false);
  assert.equal(await tokenMatches("", "secret"), false);
  assert.equal(await tokenMatches("secret-value-long", "secret"), false);
});

test("a body over the cap is refused and a small one is kept", async () => {
  const small = new Blob(["{\"events\":[]}"]).stream();
  const kept = await readLimited(small, 100);
  assert.equal(new TextDecoder().decode(kept ?? new Uint8Array()), "{\"events\":[]}");

  const big = new Blob([new Uint8Array(50)]).stream();
  assert.equal(await readLimited(big, 20), null);
});
