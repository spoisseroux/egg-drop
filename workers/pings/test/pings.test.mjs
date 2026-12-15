// The ping sender against a fake Open Cloud (no network). Run: npm test (node --test).
import { test } from "node:test";
import assert from "node:assert/strict";
import { runOnce, decode, encode, userOf, windowFilter, staleFilter, settings, STORE, SCOPE } from "../src/core.js";

const KEY = "test-key-not-real";
const NOW = Date.UTC(2026, 11, 16, 15, 0, 0); // 15:00 UTC
const NOW_MIN = Math.floor(NOW / 60000);
const BETA = "10777916361";

// A fake Open Cloud: one ordered data store per universe, the notifications endpoint and the opt-in read.
function fakeCloud({ entries = {}, optedIn = {}, failDelete = new Set(), failSend = new Set(), pageSize = 100, takenBeforeDelete = new Set() } = {}) {
  const stores = { [BETA]: { ...entries } };
  const calls = [];
  const sent = [];
  async function fetch(url, init = {}) {
    const u = new URL(url);
    const method = init.method || "GET";
    calls.push({ method, path: u.pathname, search: u.search, headers: init.headers || {}, body: init.body });
    const json = (status, body) => ({ ok: status >= 200 && status < 300, status, json: async () => body, text: async () => JSON.stringify(body) });
    if ((init.headers || {})["x-api-key"] !== KEY) return json(401, { message: "no key" });
    let m = /^\/cloud\/v2\/universes\/(\d+)\/ordered-data-stores\/([^/]+)\/scopes\/([^/]+)\/entries(?:\/([^/]+))?$/.exec(u.pathname);
    if (m) {
      const [, universe, store, scope, id] = m;
      assert.equal(store, STORE);
      assert.equal(scope, SCOPE);
      const data = stores[universe] || {};
      if (method === "GET" && !id) {
        const filter = u.searchParams.get("filter") || "";
        const f = /^entry <= (\d+)$/.exec(filter) || /^entry >= (\d+) && entry <= (\d+)$/.exec(filter);
        assert.ok(f, "the filter is 'entry <= N' or 'entry >= A && entry <= B' with single spaces: " + filter);
        const min = f.length === 3 ? Number(f[1]) : -Infinity;
        const max = Number(f[f.length - 1]);
        assert.equal(u.searchParams.get("orderBy"), "value");
        const list = Object.entries(data)
          .filter(([, v]) => Number(v) >= min && Number(v) <= max)
          .sort((a, b) => Number(a[1]) - Number(b[1]))
          .map(([k, v]) => ({ path: `universes/${universe}/ordered-data-stores/${store}/scopes/${scope}/entries/${k}`, id: k, value: v }));
        // a cursor (the last id served), as a real page token: deletes between pages do not shift it
        const after = u.searchParams.get("pageToken");
        const [afterValue, afterId] = after ? [Number(after.split(":")[0]), after.split(":")[1]] : [-Infinity, ""];
        const from = list.findIndex((e) => Number(e.value) > afterValue || (Number(e.value) === afterValue && e.id > afterId));
        const rest = from < 0 ? [] : list.slice(from);
        const page = rest.slice(0, pageSize);
        const last = page[page.length - 1];
        return json(200, { orderedDataStoreEntries: page, nextPageToken: rest.length > pageSize ? `${last.value}:${last.id}` : undefined });
      }
      if (method === "DELETE" && id) {
        const key = decodeURIComponent(id);
        if (failDelete.has(key)) return json(500, { message: "boom" });
        if (takenBeforeDelete.has(key)) delete data[key]; // another run or the game's join got there first
        if (!(key in data)) return json(404, {});
        delete data[key];
        return json(200, {});
      }
    }
    if (u.pathname === "/cloud/v2/notification-opt-in" && method === "GET") {
      const user = u.searchParams.get("user").replace("users/", "");
      return json(200, { isOptedIn: optedIn[user] !== false });
    }
    m = /^\/cloud\/v2\/users\/(\d+)\/notifications$/.exec(u.pathname);
    if (m && method === "POST") {
      // the entry must already be gone (delete before send)
      assert.ok(!(`u_${m[1]}` in stores[BETA]), "deleted before it is sent");
      if (failSend.has(m[1])) return json(429, { message: "throttled" });
      const body = JSON.parse(init.body);
      sent.push({ user: m[1], body });
      return json(200, { id: "uuid", path: `users/${m[1]}/notifications/uuid` });
    }
    return json(404, {});
  }
  return { fetch, calls, sent, stores };
}
function env(over = {}) {
  return {
    DRY_RUN: "false",
    ROBLOX_OPEN_CLOUD_KEY: KEY,
    UNIVERSES: JSON.stringify([{ name: "beta", universeId: BETA, messageIds: { pal: "pal-id", egg: "egg-id" } }]),
    ...over,
  };
}
async function run(cloud, e) {
  const lines = [];
  const summary = await runOnce({ env: e, fetch: cloud.fetch, now: NOW, log: (l) => lines.push(l) });
  return { summary, lines };
}

test("the value: due minute * 10 + kind, the same as Pings.encode / decode in the game", () => {
  assert.deepEqual(decode(encode(29_512_345, 2)), { dueMinute: 29_512_345, kind: 2 });
  assert.deepEqual(decode("295123451"), { dueMinute: 29_512_345, kind: 1 });
  assert.equal(decode(295123450), null, "kind 0 is junk");
  assert.equal(decode(295123454), null, "an unknown kind is junk");
  assert.equal(decode(-12), null);
  assert.equal(decode("abc"), null);
  assert.equal(userOf("u_123"), "123");
  assert.equal(userOf("u_0"), null);
  assert.equal(userOf("x_123"), null);
  assert.equal(windowFilter(100, 30), "entry >= 700 && entry <= 1009");
  assert.equal(staleFilter(100, 30), "entry <= 699");
});

test("DRY_RUN is on by default and on for anything but 'false'", () => {
  assert.equal(settings({}).dryRun, true);
  assert.equal(settings({ DRY_RUN: "yes" }).dryRun, true);
  assert.equal(settings({ DRY_RUN: "false" }).dryRun, false);
});

test("a due entry: deleted, then sent with the string, the launch data and the universe", async () => {
  const cloud = fakeCloud({ entries: { u_42: encode(NOW_MIN - 3, 1) } });
  const { summary } = await run(cloud, env());
  assert.equal(summary.universes.beta.sent, 1);
  assert.equal(cloud.sent.length, 1);
  const { user, body } = cloud.sent[0];
  assert.equal(user, "42");
  assert.deepEqual(body.source, { universe: `universes/${BETA}` });
  assert.equal(body.payload.type, "MOMENT");
  assert.equal(body.payload.messageId, "pal-id");
  assert.equal(body.payload.joinExperience.launchData, '{"k":"nest"}');
  assert.equal(body.payload.parameters, undefined, "no parameters: never a pet name");
  assert.equal(Object.keys(cloud.stores[BETA]).length, 0, "consumed");
  const del = cloud.calls.findIndex((c) => c.method === "DELETE");
  const post = cloud.calls.findIndex((c) => c.method === "POST");
  assert.ok(del >= 0 && post > del, "delete before send");
  assert.ok(cloud.calls.every((c) => c.headers["x-api-key"] === KEY));
});

test("not due yet: untouched", async () => {
  const cloud = fakeCloud({ entries: { u_5: encode(NOW_MIN + 30, 2) } });
  const { summary } = await run(cloud, env());
  assert.equal(summary.universes.beta.listed, 0);
  assert.equal(cloud.stores[BETA].u_5, encode(NOW_MIN + 30, 2));
});

test("a delete that fails: never sent (a miss, never a double)", async () => {
  const cloud = fakeCloud({ entries: { u_3: encode(NOW_MIN - 1, 2) }, failDelete: new Set(["u_3"]) });
  const { summary } = await run(cloud, env());
  assert.equal(summary.universes.beta.deleteFailed, 1);
  assert.equal(cloud.sent.length, 0);
});

test("junk entries (bad id or value) are deleted; not opted in: deleted, not sent", async () => {
  const cloud = fakeCloud({ entries: { bad: encode(NOW_MIN - 1, 2), u_4: encode(NOW_MIN - 1, 0) + 0, u_6: encode(NOW_MIN - 2, 2) }, optedIn: { 6: false } });
  const { summary } = await run(cloud, env());
  assert.equal(summary.universes.beta.junk, 2);
  assert.equal(summary.universes.beta.notOptedIn, 1);
  assert.equal(cloud.sent.length, 0);
  assert.equal(Object.keys(cloud.stores[BETA]).length, 0);
});

test("a failed send is counted and logged; the entry stays consumed (a miss)", async () => {
  const cloud = fakeCloud({ entries: { u_10: encode(NOW_MIN - 1, 2) }, failSend: new Set(["10"]) });
  const { summary, lines } = await run(cloud, env());
  assert.equal(summary.universes.beta.sendFailed, 1);
  assert.ok(lines.some((l) => l.includes("-> 429")));
  assert.equal(Object.keys(cloud.stores[BETA]).length, 0);
});

test("no key: nothing is read or sent", async () => {
  const cloud = fakeCloud({ entries: { u_1: encode(NOW_MIN - 1, 2) } });
  const { summary } = await run(cloud, env({ ROBLOX_OPEN_CLOUD_KEY: undefined }));
  assert.equal(summary.refused, "noKey");
  assert.equal(cloud.calls.length, 0);
});

test("wrangler.toml holds no secret and dry run is on", async () => {
  const { readFile } = await import("node:fs/promises");
  const toml = await readFile(new URL("../wrangler.toml", import.meta.url), "utf8");
  assert.ok(/DRY_RUN = "true"/.test(toml));
  assert.ok(!/ROBLOX_OPEN_CLOUD_KEY\s*=/.test(toml), "the key is a secret, never a var");
  assert.ok(/crons = \["\*\/15 \* \* \* \*"\]/.test(toml));
});

test("dry run: logs what would be sent and deleted; never deletes or sends", async () => {
  const cloud = fakeCloud({ entries: { u_11: encode(NOW_MIN - 5, 2), u_12: encode(NOW_MIN - 600, 1), u_13: encode(NOW_MIN - 2, 3) } });
  const { summary, lines } = await run(cloud, env({ DRY_RUN: "true" }));
  assert.equal(summary.universes.beta.wouldSend, 1);
  assert.equal(summary.universes.beta.wouldDeleteStale, 1);
  assert.equal(summary.universes.beta.wouldDelete, 1, "no string for treat: would delete");
  assert.ok(cloud.calls.every((c) => c.method === "GET"), "reads only");
  assert.equal(cloud.sent.length, 0);
  assert.equal(Object.keys(cloud.stores[BETA]).length, 3);
  assert.ok(lines.some((l) => l.includes("DRY RUN would send egg to user 11")));
  assert.ok(lines.some((l) => l.includes("would delete u_13")));
  assert.ok(lines.some((l) => l.includes("would delete 1 stale")));
  assert.ok(lines.every((l) => !l.includes(KEY)), "the key is never logged");
});

test("dry run: a backlog of stale entries never hides a due one (the send listing is the window only)", async () => {
  const entries = {};
  for (let i = 0; i < 1500; i++) entries[`u_${5000 + i}`] = encode(NOW_MIN - 100 - i, 2);
  entries.u_77 = encode(NOW_MIN - 1, 2);
  const cloud = fakeCloud({ entries });
  const { summary } = await run(cloud, env({ DRY_RUN: "true" }));
  assert.equal(summary.universes.beta.wouldSend, 1);
});

test("more than LATE_MINUTES past due: deleted unsent after the sends (it could land at night)", async () => {
  const cloud = fakeCloud({ entries: { u_7: encode(NOW_MIN - 31, 2), u_8: encode(NOW_MIN - 30, 2) } });
  const { summary } = await run(cloud, env());
  assert.equal(summary.universes.beta.stale, 1);
  assert.equal(summary.universes.beta.sent, 1, "30 min late is still in time");
  assert.deepEqual(cloud.sent.map((s) => s.user), ["8"]);
  assert.equal(Object.keys(cloud.stores[BETA]).length, 0);
  const post = cloud.calls.findIndex((c) => c.method === "POST");
  const staleDel = cloud.calls.findIndex((c) => c.method === "DELETE" && c.path.endsWith("/u_7"));
  assert.ok(post < staleDel, "the stale cleanup runs after the sends");
});

test("no string for the kind: deleted, never sent, so it cannot block the listing", async () => {
  const cloud = fakeCloud({ entries: { u_9: encode(NOW_MIN - 1, 2) } });
  const { summary } = await run(cloud, env({ UNIVERSES: JSON.stringify([{ name: "beta", universeId: BETA, messageIds: { pal: "pal-id", egg: "" } }]) }));
  assert.equal(summary.universes.beta.noString, 1);
  assert.equal(cloud.sent.length, 0);
  assert.equal(cloud.stores[BETA].u_9, undefined);
});

test("a 404 on the delete (another run or the game's join took it): never sent", async () => {
  const cloud = fakeCloud({ entries: { u_21: encode(NOW_MIN - 1, 2) }, takenBeforeDelete: new Set(["u_21"]) });
  const { summary } = await run(cloud, env());
  assert.equal(summary.universes.beta.gone, 1);
  assert.equal(summary.universes.beta.sent, 0);
  assert.equal(cloud.sent.length, 0);
});

test("two overlapping runs on the same entry send it once", async () => {
  const cloud = fakeCloud({ entries: { u_31: encode(NOW_MIN - 1, 2) } });
  await Promise.all([run(cloud, env()), run(cloud, env())]);
  assert.equal(cloud.sent.length, 1);
});

test("pages are followed; MAX_SENDS caps a run, the rest are deferred", async () => {
  const entries = {};
  for (let i = 1; i <= 7; i++) entries[`u_${100 + i}`] = encode(NOW_MIN - i, 2);
  const cloud = fakeCloud({ entries, pageSize: 3 });
  const { summary } = await run(cloud, env({ MAX_SENDS: "5" }));
  assert.equal(summary.universes.beta.listed, 7);
  assert.equal(summary.universes.beta.sent, 5);
  assert.equal(summary.universes.beta.deferred, 2);
  assert.equal(Object.keys(cloud.stores[BETA]).length, 2, "the rest wait for the next run");
});

test("the free plan: never more than 50 outbound requests a run, two universes, a big backlog", async () => {
  const entries = {};
  for (let i = 0; i < 80; i++) entries[`u_${200 + i}`] = encode(NOW_MIN - (i % 25), 2);
  for (let i = 0; i < 80; i++) entries[`u_${900 + i}`] = encode(NOW_MIN - 200 - i, 2);
  const cloud = fakeCloud({ entries });
  const two = JSON.stringify([
    { name: "beta", universeId: BETA, messageIds: { pal: "p", egg: "e" } },
    { name: "live", universeId: "10774758591", messageIds: { pal: "p", egg: "e" } },
  ]);
  const { summary } = await run(cloud, env({ UNIVERSES: two }));
  assert.ok(cloud.calls.length <= 50, `requests ${cloud.calls.length}`);
  assert.equal(summary.requests, cloud.calls.length);
  assert.equal(summary.universes.beta.sent, 15, "MAX_SENDS 15 by default (3 requests a send)");
  assert.equal(settings({ MAX_REQUESTS: "1000", MAX_SENDS: "300" }).maxRequests, 1000, "a paid plan raises both");
});

test("wrangler.toml: the free plan's numbers", async () => {
  const { readFile } = await import("node:fs/promises");
  const toml = await readFile(new URL("../wrangler.toml", import.meta.url), "utf8");
  assert.ok(/MAX_REQUESTS = "50"/.test(toml) && /MAX_SENDS = "15"/.test(toml));
});

test(".gitignore keeps node_modules, .wrangler and .dev.vars out", async () => {
  const { readFile } = await import("node:fs/promises");
  const text = await readFile(new URL("../.gitignore", import.meta.url), "utf8");
  for (const line of ["node_modules/", ".wrangler/", ".dev.vars"]) assert.ok(text.split(/\r?\n/).includes(line), line);
});
