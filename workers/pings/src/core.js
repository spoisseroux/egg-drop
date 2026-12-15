// The ping sender's logic (retention slice 8, artifacts/handoff-2026-12/PLAN-RETENTION.md row 8). Pure apart from the
// injected fetch: index.js wires it to the Worker's cron. The game (src/server/PingHost.lua) writes the queue; this is
// the ONE sender. It reads due entries from the Open Cloud ordered data store, deletes each one, then sends it as an
// Open Cloud user notification. Delete BEFORE send (Fable's rule): a failure misses a ping, never doubles one. Only a
// 2xx DELETE consumes an entry: a 404 means someone else took it (an overlapping run, or the game's join delete), so it
// is never sent (code review 1).
//
// Queue: ordered data store "Pings_v1", scope "global", entry id "u_<userId>", value = due minute (UTC minutes since the
// epoch) * 10 + kind (1 pal, 2 egg, 3 treat). Mirrors src/shared/Pings.lua; keep the two in step.
//
// One run, two phases, both under one request budget (MAX_REQUESTS; the Workers free plan allows 50 subrequests a run):
//   1. send     per universe, the due window only (LATE_MINUTES back to now), oldest first. Stale entries are never in this
//               listing, so a backlog of them can never starve the sends (code review 6).
//   2. clean    per universe, the stale range (older than the window) with what budget is left: deleted (dry run: counted
//               and logged as "would delete").

export const STORE = "Pings_v1";
export const SCOPE = "global";
export const KINDS = Object.freeze({ 1: "pal", 2: "egg", 3: "treat" });
// Launch data per kind: a label only, whitelisted by Pings.parseLaunch in the game.
export const LAUNCH = Object.freeze({ pal: '{"k":"nest"}', egg: '{"k":"nest"}', treat: '{"k":"treat"}' });
export const API = "https://apis.roblox.com";

// value -> { dueMinute, kind } or null (junk, kind 0 or unknown).
export function decode(value) {
  const n = typeof value === "string" ? Number(value) : value;
  if (typeof n !== "number" || !Number.isSafeInteger(n) || n < 10) return null;
  const kind = n % 10;
  if (!KINDS[kind]) return null;
  return { dueMinute: (n - kind) / 10, kind };
}
export function encode(dueMinute, kind) {
  return dueMinute * 10 + kind;
}
// "u_123" -> "123" (a string: user ids can pass 2^53 one day) or null.
export function userOf(id) {
  const m = typeof id === "string" ? /^u_([1-9][0-9]{0,18})$/.exec(id) : null;
  return m ? m[1] : null;
}
// The listing filters (every token separated by one space, as the docs ask).
// The due window: due from (nowMinute - lateMinutes) to nowMinute.
export function windowFilter(nowMinute, lateMinutes) {
  return `entry >= ${(nowMinute - lateMinutes) * 10} && entry <= ${nowMinute * 10 + 9}`;
}
// Stale: due before the window.
export function staleFilter(nowMinute, lateMinutes) {
  return `entry <= ${(nowMinute - lateMinutes) * 10 - 1}`;
}

function flag(v, fallback) {
  if (v === undefined || v === null || v === "") return fallback;
  return !(String(v).toLowerCase() === "false" || String(v) === "0");
}
function int(v, fallback) {
  const n = Number(v);
  return Number.isFinite(n) && n >= 0 ? Math.floor(n) : fallback;
}
// The Worker's settings from its env ([vars] in wrangler.toml; the key is a secret).
export function settings(env) {
  let universes = [];
  try {
    universes = JSON.parse(env.UNIVERSES || "[]");
  } catch {
    universes = [];
  }
  return {
    dryRun: flag(env.DRY_RUN, true), // ON unless explicitly "false"
    checkOptIn: flag(env.CHECK_OPT_IN, true),
    lateMinutes: int(env.LATE_MINUTES, 30),
    maxPages: int(env.MAX_PAGES, 10),
    maxSends: int(env.MAX_SENDS, 15),
    maxRequests: int(env.MAX_REQUESTS, 50),
    universes: Array.isArray(universes) ? universes.filter((u) => u && /^[0-9]+$/.test(String(u.universeId))) : [],
    key: typeof env.ROBLOX_OPEN_CLOUD_KEY === "string" ? env.ROBLOX_OPEN_CLOUD_KEY : "",
  };
}

// One cron run. deps = { env, fetch, now (ms), log(line) }. -> a summary per universe.
export async function runOnce({ env, fetch, now, log }) {
  const s = settings(env);
  const say = (line) => log(`[pings] ${line}`);
  const summary = { dryRun: s.dryRun, universes: {}, requests: 0 };
  if (!s.key) {
    say(s.dryRun ? "dry run with no key: nothing can be read; set the secret to see what would be sent" : "no ROBLOX_OPEN_CLOUD_KEY secret: nothing done");
    summary.refused = "noKey";
    return summary;
  }
  const headers = { "x-api-key": s.key };
  const nowMinute = Math.floor(now / 60000);
  // Every outbound request goes through call(): null once the run's budget is spent.
  const left = () => s.maxRequests - summary.requests;
  const call = async (url, init) => {
    if (left() <= 0) return null;
    summary.requests++;
    try {
      return await fetch(url, init);
    } catch (e) {
      return { ok: false, status: 0, error: e, json: async () => ({}), text: async () => String(e && e.message) };
    }
  };
  // DELETE: "ok" (2xx, this run consumed it), "gone" (404: someone else did), "failed", "budget"
  const del = async (base, id) => {
    const r = await call(`${base}/${encodeURIComponent(id)}`, { method: "DELETE", headers });
    if (!r) return "budget";
    if (r.ok) return "ok";
    return r.status === 404 ? "gone" : "failed";
  };
  const list = async (base, filter, pageToken) => {
    const q = new URLSearchParams({ maxPageSize: "100", orderBy: "value", filter });
    if (pageToken) q.set("pageToken", pageToken);
    const r = await call(`${base}?${q}`, { method: "GET", headers });
    if (!r) return { budget: true };
    if (!r.ok) return { failed: r.status };
    try {
      const body = await r.json();
      return { entries: Array.isArray(body.orderedDataStoreEntries) ? body.orderedDataStoreEntries : [], next: body.nextPageToken || "" };
    } catch {
      return { failed: "json" };
    }
  };
  const perSend = s.checkOptIn ? 3 : 2;
  let sends = 0;
  const bases = s.universes.map((u) => ({
    u,
    name: String(u.name || u.universeId),
    base: `${API}/cloud/v2/universes/${u.universeId}/ordered-data-stores/${STORE}/scopes/${SCOPE}/entries`,
  }));
  for (const { name } of bases) {
    summary.universes[name] = {
      listed: 0, sent: 0, wouldSend: 0, stale: 0, wouldDeleteStale: 0, junk: 0, noString: 0, wouldDelete: 0, notOptedIn: 0,
      gone: 0, deleteFailed: 0, sendFailed: 0, listFailed: 0, deferred: 0,
    };
  }

  // ── 1. send: the due window ──────────────────────────────────────────────────────────────────────────────────────
  for (const { u, name, base } of bases) {
    const tally = summary.universes[name];
    let pageToken = "";
    for (let page = 0; page < s.maxPages; page++) {
      const res = await list(base, windowFilter(nowMinute, s.lateMinutes), pageToken);
      if (res.budget) break;
      if (res.failed) {
        tally.listFailed++;
        say(`${name}: list ${res.failed}`);
        break;
      }
      for (const entry of res.entries) {
        tally.listed++;
        const id = entry.id || String(entry.path || "").split("/").pop();
        const user = userOf(id);
        const d = decode(entry.value);
        if (!user || !d) {
          tally.junk++;
          if (s.dryRun) {
            tally.wouldDelete++;
            say(`${name}: DRY RUN would delete junk entry ${id}`);
          } else await del(base, id);
          continue;
        }
        if (d.dueMinute > nowMinute) continue; // not due (the filter should not return it)
        const kind = KINDS[d.kind];
        const messageId = u.messageIds && typeof u.messageIds[kind] === "string" ? u.messageIds[kind] : "";
        if (!messageId) {
          // it can never be sent: deleted (dry run: logged), so it never blocks the listing
          tally.noString++;
          if (s.dryRun) {
            tally.wouldDelete++;
            say(`${name}: DRY RUN would delete ${id} (no string for ${kind})`);
          } else await del(base, id);
          continue;
        }
        if (s.dryRun) {
          tally.wouldSend++;
          say(`${name}: DRY RUN would send ${kind} to user ${user} (due ${new Date(d.dueMinute * 60000).toISOString()})`);
          continue;
        }
        if (sends >= s.maxSends || left() < perSend) {
          tally.deferred++; // the next run (it is still in the window for up to LATE_MINUTES)
          continue;
        }
        if (s.checkOptIn) {
          const q2 = new URLSearchParams({ user: `users/${user}`, universe: `universes/${u.universeId}` });
          const r = await call(`${API}/cloud/v2/notification-opt-in?${q2}`, { method: "GET", headers });
          if (r && r.ok) {
            let o = null;
            try {
              o = await r.json();
            } catch {}
            if (o && o.isOptedIn === false) {
              await del(base, id);
              tally.notOptedIn++;
              continue;
            }
          }
          // unknown (an error): Roblox checks the opt-in at send time anyway
        }
        const taken = await del(base, id);
        if (taken === "gone") {
          tally.gone++; // another run or the game's join took it: never sent here
          continue;
        }
        if (taken !== "ok") {
          tally.deleteFailed++;
          continue; // never send what this run did not consume
        }
        sends++;
        const payload = {
          source: { universe: `universes/${u.universeId}` },
          payload: {
            type: "MOMENT",
            messageId,
            joinExperience: { launchData: LAUNCH[kind] },
            analyticsData: { category: `ping_${kind}` },
          },
        };
        const r = await call(`${API}/cloud/v2/users/${user}/notifications`, {
          method: "POST",
          headers: { ...headers, "content-type": "application/json" },
          body: JSON.stringify(payload),
        });
        if (r && r.ok) tally.sent++;
        else {
          tally.sendFailed++;
          let text = "";
          try {
            text = r ? (await r.text()).slice(0, 200) : "no budget";
          } catch {}
          say(`${name}: send ${kind} to ${user} -> ${r ? r.status : "-"} ${text}`);
        }
      }
      pageToken = res.next;
      if (!pageToken) break;
    }
  }

  // ── 2. clean: the stale range, with what is left ─────────────────────────────────────────────────────────────────
  for (const { name, base } of bases) {
    const tally = summary.universes[name];
    if (left() <= 1) break;
    const res = await list(base, staleFilter(nowMinute, s.lateMinutes), "");
    if (!res.entries) continue;
    for (const entry of res.entries) {
      const id = entry.id || String(entry.path || "").split("/").pop();
      if (s.dryRun) {
        tally.wouldDeleteStale++;
        continue;
      }
      const taken = await del(base, id);
      if (taken === "budget") break;
      if (taken === "ok" || taken === "gone") tally.stale++;
    }
    if (s.dryRun && tally.wouldDeleteStale) say(`${name}: DRY RUN would delete ${tally.wouldDeleteStale} stale entries (first page)`);
  }
  for (const { name } of bases) say(`${name}: ${JSON.stringify(summary.universes[name])}`);
  say(`requests ${summary.requests}/${s.maxRequests}`);
  return summary;
}
