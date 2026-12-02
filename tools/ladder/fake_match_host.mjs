#!/usr/bin/env node
// A stand-in for Godot in the ladder's HTTP test (tools/ladder/test_ladder_http.mjs): started by the ladder exactly as
// it starts a real match host (`<godot> --headless ... -- relay:... match:... ladder:...`, the secret in MATCH_SECRET),
// it opens no room and plays nothing: it says the room is open, waits FAKE_LENGTH seconds and reports a result
// (FAKE_WINNER seat wins; FAKE_REJOIN=1 also reports a rejoin half way). `--version` answers like Godot.
import crypto from "node:crypto";

if (process.argv.includes("--version")) { console.log("4.7.fake"); process.exit(0); }
const args = {};
for (const a of process.argv.slice(process.argv.indexOf("--") + 1)) { const i = a.indexOf(":"); if (i > 0) args[a.slice(0, i)] = a.slice(i + 1); }
const secret = process.env.MATCH_SECRET || "";
const post = async (p, d) => {
  const body = JSON.stringify(d);
  const sig = crypto.createHmac("sha256", secret).update(body).digest("hex");
  const r = await fetch(args.ladder + p, { method: "POST", headers: { "Content-Type": "application/json", "X-Ladder-Sig": sig }, body });
  console.log(`[server] posted ${p}: ${r.status}`);
};
const wait = (s) => new Promise((ok) => setTimeout(ok, s * 1000));
process.on("SIGTERM", () => process.exit(0));
console.log(`[server] fake match ${args.match} (secret ${secret ? "given" : "MISSING"}, secret on the command line: ${process.argv.some((a) => a.startsWith("secret:"))})`);
await wait(0.5);
await post("/internal/ready", { match: args.match });
const len = Number(process.env.FAKE_LENGTH || 3);
await wait(len / 2);
if (process.env.FAKE_REJOIN === "1") await post("/internal/rejoined", { match: args.match, seat: 1 });
await wait(len / 2);
const w = Number(process.env.FAKE_WINNER || 0);
await post("/internal/result", { match: args.match, outcome: "win", winner_seat: w, length: len, map: args.map, end_note: "surrender",
  players: [{ sid: args.sid0, seat: 0, faction: args.f0 === "random" ? "crown" : args.f0 }, { sid: args.sid1, seat: 1, faction: args.f1 === "random" ? "brood" : args.f1 }], audit: {} });
process.exit(0);
