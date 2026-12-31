// Runs the GMglTF HTML5 export in headless Edge and collects the console.
//   node tools/web/gl_cdp.mjs <url> <outdir> <plan.json>
// plan.json: {"pre": [steps run before the page loads], "steps": [steps run after]}. Steps:
//   {"wait": ms}
//   {"cdp": ["Domain.method", {params}]}   any DevTools command (sensor overrides: Emulation.setSensorOverrideEnabled,
//                                          Emulation.setSensorOverrideReadings, DeviceOrientation.setDeviceOrientationOverride)
//   {"eval": "js"}                          result to console.txt
//   {"click": [x, y]}                       mouse click (CSS pixels)
//   {"holds": "text", "timeout": ms}        a picture at every "GMGLTF hold <name>" line until a line contains text
//   {"shot": "name"}                        screenshot -> name.png
//   {"until": "text", "timeout": ms}        wait until a console line contains text
// Writes <outdir>/console.txt.
import { spawn } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

const [url, out, planFile] = process.argv.slice(2);
const plan = JSON.parse(fs.readFileSync(planFile, "utf8"));
fs.mkdirSync(out, { recursive: true });
// EDGE_PORT: use a headless Edge that is already listening (serve_run.sh: on another machine, through ssh)
const port = +process.env.EDGE_PORT || 9340 + Math.floor(Math.random() * 50);
const profile = path.join(out, "profile_" + Date.now());
const edge = process.env.EDGE_PORT ? { kill() {} } : spawn("C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe", [
  "--headless=new", `--remote-debugging-port=${port}`, `--user-data-dir=${profile}`, "--no-first-run",
  "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--mute-audio", "--window-size=1280,720", "about:blank"],
  { stdio: "ignore" });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const logs = [];
// never leave a headless Edge behind
setTimeout(async () => { logs.push("[timeout] whole run"); try { await Promise.race([send("Browser.close"), sleep(2000)]); } catch {} fs.writeFileSync(path.join(out, "console.txt"), logs.join(String.fromCharCode(10))); edge.kill(); process.exit(1); }, plan.timeout || 150000);
let target;
for (let i = 0; i < 600 && !target; i++) {
  await sleep(200);
  try { target = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find((t) => t.type === "page"); } catch {}
}
if (!target) { console.error("Edge did not start"); edge.kill(); process.exit(1); }
const ws = new WebSocket(target.webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener("open", r));
let id = 0; const pending = new Map();
ws.addEventListener("message", (m) => {
  const msg = JSON.parse(m.data);
  if (msg.id && pending.has(msg.id)) { pending.get(msg.id)(msg); pending.delete(msg.id); }
  if (msg.method === "Runtime.consoleAPICalled")
    logs.push(`[${msg.params.type}] ` + msg.params.args.map((a) => a.value ?? a.description ?? "").join(" "));
  if (msg.method === "Runtime.exceptionThrown")
    { const e = msg.params.exceptionDetails; logs.push("[exception] " + (e.exception?.description || e.text) + ' ' + JSON.stringify(e.exception?.preview?.properties ?? '').slice(0, 1500) + ' ' + JSON.stringify(e.stackTrace?.callFrames?.map(f => f.functionName + ':' + f.columnNumber).slice(0, 12) ?? '')); }
});
const send = (method, params = {}) => new Promise((r) => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const mouse = async (type, x, y) => send("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });

async function run(steps) {
  for (const s of steps) {
    if (s.wait) await sleep(s.wait);
    if (s.cdp) {
      const r = await send(s.cdp[0], s.cdp[1] || {});
      if (r.error) logs.push(`[cdp-error] ${s.cdp[0]}: ${JSON.stringify(r.error)}`);
    }
    if (s.eval) {
      const r = await send("Runtime.evaluate", { expression: s.eval, awaitPromise: true, returnByValue: true });
      logs.push("[eval] " + JSON.stringify(r.result?.result?.value ?? r.result?.exceptionDetails?.text));
    }
    if (s.click) { await mouse("mouseMoved", ...s.click); await sleep(50); await mouse("mousePressed", ...s.click); await sleep(400); await mouse("mouseReleased", ...s.click); }
    if (s.until) {
      const t0 = Date.now();
      while (!logs.some((l) => l.includes(s.until)) && Date.now() - t0 < (s.timeout || 60000)) await sleep(250);
      if (!logs.some((l) => l.includes(s.until))) logs.push(`[timeout] waiting for "${s.until}"`);
    }
    if (s.holds) {
      // the demo stands still after logging "hold <name>": a picture of each, until a line contains s.holds
      const t0 = Date.now(); let seen = 0;
      while (Date.now() - t0 < (s.timeout || 300000)) {
        for (; seen < logs.length; seen++) {
          const m = logs[seen].match(/GMGLTF hold (\S+)/);
          if (!m) continue;
          await sleep(300);
          const r = await send("Page.captureScreenshot", { format: "png" });
          if (r.result?.data) fs.writeFileSync(path.join(out, "gmgltf_autotest_" + m[1] + ".png"), Buffer.from(r.result.data, "base64"));
          const f9 = { key: "F9", code: "F9", windowsVirtualKeyCode: 120, nativeVirtualKeyCode: 120 };
          await send("Input.dispatchKeyEvent", { type: "rawKeyDown", ...f9 }); await sleep(600);
          await send("Input.dispatchKeyEvent", { type: "keyUp", ...f9 });
        }
        if (logs.some((l) => l.includes(s.holds))) break;
        await sleep(100);
      }
      if (!logs.some((l) => l.includes(s.holds))) logs.push(`[timeout] waiting for "${s.holds}"`);
    }
    if (s.shot) {
      const r = await send("Page.captureScreenshot", { format: "png" });
      if (r.result?.data) fs.writeFileSync(path.join(out, s.shot + ".png"), Buffer.from(r.result.data, "base64"));
    }
  }
}

await send("Runtime.enable"); await send("Page.enable");
await send("Emulation.setDeviceMetricsOverride", { width: 1300, height: 740, deviceScaleFactor: 1, mobile: false });
await run(plan.pre || []);
await send("Page.navigate", { url });
await run(plan.steps || []);
fs.writeFileSync(path.join(out, "console.txt"), logs.join("\n") + "\n");
await Promise.race([send("Browser.close"), sleep(2000)]);
ws.close();
edge.kill();
process.exit(0);
