// The ping sender (retention slice 8): a Cloudflare Worker on a cron (wrangler.toml), the ONE sender of the game's pings.
// DRY_RUN is on unless set to "false". The Open Cloud key is the secret ROBLOX_OPEN_CLOUD_KEY (never in the repo).
// No public HTTP endpoint: every request gets 404.
import { runOnce } from "./core.js";

export default {
  async scheduled(event, env, ctx) {
    ctx.waitUntil(
      runOnce({ env, fetch: (url, init) => fetch(url, init), now: event.scheduledTime || Date.now(), log: (line) => console.log(line) })
    );
  },
  async fetch() {
    return new Response("Not found", { status: 404 });
  },
};
