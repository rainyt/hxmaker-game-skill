#!/usr/bin/env node
// 无头 Chrome 验证脚本：本地静态服务器 + CDP 截图 + 收集 console / 异常 / 失败请求
// 依赖 Node 22+（内置 fetch 与 WebSocket）
if (typeof fetch !== 'function' || typeof WebSocket !== 'function') {
  console.error('verify.mjs 需要 Node 22 或更高版本（当前版本缺少内置 fetch/WebSocket）: ' + process.version);
  process.exit(2);
}
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import net from 'node:net';
import { spawn } from 'node:child_process';

const MIME = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json', '.css': 'text/css', '.png': 'image/png',
  '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.gif': 'image/gif', '.svg': 'image/svg+xml',
  '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wav': 'audio/wav', '.m4a': 'audio/mp4',
  '.xml': 'application/xml', '.txt': 'text/plain; charset=utf-8', '.fnt': 'text/plain',
  '.atlas': 'text/plain', '.woff': 'font/woff', '.woff2': 'font/woff2', '.ttf': 'font/ttf',
  '.bin': 'application/octet-stream', '.astc': 'application/octet-stream', '.glb': 'model/gltf-binary'
};

function parseArgs(argv) {
  const args = { dir: 'Export/html5/bin', out: 'verify.png', wait: 2000, width: 1280, height: 720, scale: 1, click: null, clickWait: null, query: '', eval: null, hold: [], steps: null, stepsFile: null };
  for (let i = 0; i < argv.length; i++) {
    const k = argv[i];
    if (!k.startsWith('--')) continue;
    // 支持 --click-wait 这类连字符参数，映射为 clickWait
    const key = k.slice(2).replace(/-([a-z])/g, (_, c) => c.toUpperCase());
    if (key === 'help') { args.help = true; continue; }
    const v = argv[++i];
    if (key === 'wait' || key === 'width' || key === 'height' || key === 'scale' || key === 'clickWait') args[key] = Number(v);
    else if (key === 'hold') args.hold.push(v);
    else args[key] = v;
  }
  return args;
}
const args = parseArgs(process.argv.slice(2));
if (args.help) {
  console.log(`用法: node verify.mjs [--dir Export/html5/bin] [--out verify.png] [--wait 2000] [--width 1280] [--height 720] [--scale 1] [--click X,Y] [--click-wait 800] [--hold KeyD:600] [--query "?a=1"] [--eval "js expression"]
  或:  --steps "wait:500;shot:menu.png;click:640,454;wait:1200;shot:play.png;expect:SNAKE_START"
       --steps-file scripts/verify-steps.txt   （每行一个步骤，或用分号分隔，忽略空行和 # 注释）
  步骤: wait:毫秒 | shot:路径.png | click:X,Y | hold:键名:毫秒 | keydown:键名 | keyup:键名 | eval:表达式 | expect:console文本 | waitFor:console文本:超时毫秒`);
  process.exit(0);
}
const rootDir = path.resolve(args.dir);
if (!fs.existsSync(path.join(rootDir, 'index.html'))) {
  console.error(`未找到 ${rootDir}/index.html，请先构建 html5`);
  process.exit(2);
}
function findChrome() {
  const candidates = [process.env.CHROME_PATH, '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    '/Applications/Chromium.app/Contents/MacOS/Chromium', '/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge',
    '/usr/bin/google-chrome', '/usr/bin/google-chrome-stable', '/usr/bin/chromium', '/usr/bin/chromium-browser'];
  for (const c of candidates) if (c && fs.existsSync(c)) return c;
  return null;
}
const chromePath = findChrome();
if (!chromePath) { console.error('未找到 Chrome，可设置 CHROME_PATH'); process.exit(2); }

function freePort() {
  return new Promise((resolve, reject) => {
    const s = net.createServer();
    s.on('error', reject);
    s.listen(0, '127.0.0.1', () => { const p = s.address().port; s.close(() => resolve(p)); });
  });
}
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const withTimeout = (p, ms, label) => Promise.race([p, new Promise((_, rej) => setTimeout(() => rej(new Error('超时: ' + label)), ms))]);

// 常用按键映射：名称 -> { key, code, vk }
function describeKey(name) {
  const special = {
    Space: [' ', 'Space', 32], Enter: ['Enter', 'Enter', 13], Escape: ['Escape', 'Escape', 27],
    Tab: ['Tab', 'Tab', 9], Backspace: ['Backspace', 'Backspace', 8],
    ArrowLeft: ['ArrowLeft', 'ArrowLeft', 37], ArrowUp: ['ArrowUp', 'ArrowUp', 38],
    ArrowRight: ['ArrowRight', 'ArrowRight', 39], ArrowDown: ['ArrowDown', 'ArrowDown', 40]
  };
  if (special[name]) { const [key, code, vk] = special[name]; return { key, code, vk }; }
  if (/^Key[A-Z]$/.test(name)) return { key: name.slice(3).toLowerCase(), code: name, vk: 65 + name.charCodeAt(3) - 65 };
  if (/^Digit[0-9]$/.test(name)) return { key: name.slice(5), code: name, vk: 48 + Number(name.slice(5)) };
  return { key: name, code: name, vk: 0 };
}

// 本地静态服务器（模拟 lime test html5 的本地站点）
const server = http.createServer((req, res) => {
  try {
    const u = new URL(req.url, 'http://127.0.0.1');
    let p = decodeURIComponent(u.pathname);
    if (p.endsWith('/')) p += 'index.html';
    const full = path.join(rootDir, p);
    if (!full.startsWith(rootDir) || !fs.existsSync(full) || fs.statSync(full).isDirectory()) {
      res.writeHead(404, { 'Content-Type': 'text/plain' }); res.end('Not Found: ' + p); return;
    }
    res.writeHead(200, { 'Content-Type': MIME[path.extname(full).toLowerCase()] || 'application/octet-stream', 'Cache-Control': 'no-store' });
    fs.createReadStream(full).pipe(res);
  } catch (e) { res.writeHead(500); res.end(String(e)); }
});
const webPort = await freePort();
await new Promise((r) => server.listen(webPort, '127.0.0.1', r));

const debugPort = await freePort();
const profileDir = fs.mkdtempSync(path.join(os.tmpdir(), 'hxmaker-chrome-'));
const chrome = spawn(chromePath, [
  '--headless=new', `--remote-debugging-port=${debugPort}`, `--user-data-dir=${profileDir}`,
  `--window-size=${args.width},${args.height}`, '--no-first-run', '--no-default-browser-check',
  '--disable-extensions', '--hide-scrollbars', '--mute-audio', '--autoplay-policy=no-user-gesture-required',
  '--enable-unsafe-swiftshader', '--disable-background-timer-throttling', '--disable-renderer-backgrounding',
  'about:blank'
], { stdio: ['ignore', 'ignore', 'pipe'] });
let chromeErr = '';
chrome.stderr.on('data', (d) => { chromeErr += String(d); });
process.on('exit', () => { try { chrome.kill('SIGKILL'); } catch {} try { fs.rmSync(profileDir, { recursive: true, force: true }); } catch {} });

const summary = { url: '', screenshot: path.resolve(args.out), shots: [], console: [], exceptions: [], failedRequests: [], evalResult: null, evals: [], expects: [], ok: true };
let exitCode = 1;
try {
  let version = null;
  for (let i = 0; i < 100; i++) {
    try { const r = await fetch(`http://127.0.0.1:${debugPort}/json/version`); if (r.ok) { version = await r.json(); break; } } catch {}
    await sleep(100);
  }
  if (!version) throw new Error('Chrome 调试端口未就绪: ' + chromeErr.slice(-400));
  const listRes = await fetch(`http://127.0.0.1:${debugPort}/json/list`);
  const targets = await listRes.json();
  const target = targets.find((t) => t.type === 'page');
  if (!target) throw new Error('未找到 page target');
  const ws = new WebSocket(target.webSocketDebuggerUrl);
  await withTimeout(new Promise((resolve, reject) => { ws.addEventListener('open', resolve); ws.addEventListener('error', () => reject(new Error('WS 连接失败'))); }), 8000, 'WS 连接');
  let nextId = 1;
  const pending = new Map();
  let loadResolve = null;
  ws.addEventListener('message', (ev) => {
    const msg = JSON.parse(String(ev.data));
    if (msg.id && pending.has(msg.id)) { const { resolve, reject } = pending.get(msg.id); pending.delete(msg.id); msg.error ? reject(new Error(JSON.stringify(msg.error))) : resolve(msg.result); return; }
    const m = msg.method;
    if (m === 'Page.loadEventFired' && loadResolve) { loadResolve(); loadResolve = null; }
    else if (m === 'Runtime.consoleAPICalled') {
      const text = msg.params.args.map((a) => a.value !== undefined ? (typeof a.value === 'string' ? a.value : JSON.stringify(a.value)) : (a.description || a.type)).join(' ');
      summary.console.push({ type: msg.params.type, text });
    } else if (m === 'Runtime.exceptionThrown') {
      const d = msg.params.exceptionDetails;
      summary.exceptions.push(d.exception?.description || d.text || 'unknown exception');
    } else if (m === 'Log.entryAdded') {
      const e = msg.params.entry;
      if (e.level === 'error' || e.level === 'warning') summary.console.push({ type: 'log-' + e.level, text: `${e.text}${e.url ? ' (' + e.url + ')' : ''}` });
    } else if (m === 'Network.responseReceived') {
      if (msg.params.response.status >= 400) summary.failedRequests.push(`${msg.params.response.status} ${msg.params.response.url}`);
    } else if (m === 'Network.loadingFailed') {
      if (!msg.params.canceled && msg.params.errorText !== 'net::ERR_ABORTED') summary.failedRequests.push(`FAILED ${msg.params.errorText} ${msg.params.requestId}`);
    }
  });
  const send = (method, params = {}) => withTimeout(new Promise((resolve, reject) => { const id = nextId++; pending.set(id, { resolve, reject }); ws.send(JSON.stringify({ id, method, params })); }), 15000, method);
  await send('Page.enable'); await send('Runtime.enable'); await send('Log.enable'); await send('Network.enable');
  const consoleText = () => summary.console.map((m) => m.text).join('\n');
  const clickAt = async (x, y) => {
    await send('Input.dispatchMouseEvent', { type: 'mousePressed', x: x * args.scale, y: y * args.scale, button: 'left', clickCount: 1 });
    await send('Input.dispatchMouseEvent', { type: 'mouseReleased', x: x * args.scale, y: y * args.scale, button: 'left', clickCount: 1 });
  };
  const keyEvent = (type, name) => {
    const k = describeKey(name);
    return send('Input.dispatchKeyEvent', { type, key: k.key, code: k.code, windowsVirtualKeyCode: k.vk, nativeVirtualKeyCode: k.vk });
  };
  const evalInPage = async (label, expression) => {
    const r = await send('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true });
    if (r.exceptionDetails) {
      const text = r.exceptionDetails.exception?.description || r.exceptionDetails.text || 'eval failed';
      summary.console.push({ type: 'eval-error', text });
      summary.evals.push({ label, expression, value: null, error: text });
      summary.evalResult = null;
    } else {
      summary.evalResult = r.result?.value ?? r.result?.description ?? null;
      summary.evals.push({ label, expression, value: summary.evalResult, error: null });
    }
    return summary.evalResult;
  };
  const takeShot = async (file) => {
    const target = path.resolve(file);
    fs.mkdirSync(path.dirname(target), { recursive: true });
    const shot = await send('Page.captureScreenshot', { format: 'png' });
    fs.writeFileSync(target, Buffer.from(shot.data, 'base64'));
    summary.shots.push(target);
    return target;
  };
  const checkExpect = (text, passed, timeout) => {
    summary.expects.push({ text, passed, timeout: timeout ?? null });
    if (!passed) summary.ok = false;
    return passed;
  };
  await send('Emulation.setDeviceMetricsOverride', { width: args.width, height: args.height, deviceScaleFactor: args.scale, mobile: false });
  const loaded = new Promise((r) => { loadResolve = r; setTimeout(r, 12000); });
  summary.url = `http://127.0.0.1:${webPort}/index.html${args.query}`;
  await send('Page.navigate', { url: summary.url });
  await loaded;
  // 读取场景步骤（内联 --steps 或 --steps-file）
  let stepList = null;
  if (args.stepsFile) {
    // 步骤文件按行分隔（因此 eval 表达式里可以写分号），忽略空行与 # 注释
    const raw = fs.readFileSync(path.resolve(args.stepsFile), 'utf8');
    stepList = raw.split(/\r?\n/).map((x) => x.trim()).filter((x) => x && !x.startsWith('#'));
  } else if (args.steps) {
    stepList = String(args.steps).split(';').map((x) => x.trim()).filter(Boolean);
  }

  if (stepList) {
    // 场景模式：按步骤依次执行，可穿插多次截图、点击、按键、页面求值与断言
    let shotCount = 0;
    for (const raw of stepList) {
      const idx = raw.indexOf(':');
      const action = idx === -1 ? raw : raw.slice(0, idx);
      const rest = idx === -1 ? '' : raw.slice(idx + 1);
      if (action === 'wait') {
        await sleep(Number(rest) || 0);
      } else if (action === 'shot') {
        await takeShot(rest || args.out);
        shotCount++;
      } else if (action === 'click') {
        const [x, y] = rest.split(',').map(Number);
        await clickAt(x, y);
      } else if (action === 'hold') {
        const parts = rest.split(':');
        const name = parts[0];
        const ms = Number(parts[1] || 300);
        await keyEvent('rawKeyDown', name);
        await sleep(ms);
        await keyEvent('keyUp', name);
      } else if (action === 'keydown') {
        await keyEvent('rawKeyDown', rest.trim());
      } else if (action === 'keyup') {
        await keyEvent('keyUp', rest.trim());
      } else if (action === 'eval') {
        await evalInPage('step', rest);
      } else if (action === 'expect') {
        const found = consoleText().includes(rest);
        checkExpect(rest, found, null);
      } else if (action === 'waitFor') {
        const cut = rest.lastIndexOf(':');
        const text = cut > 0 ? rest.slice(0, cut) : rest;
        const timeout = cut > 0 ? Number(rest.slice(cut + 1)) || 3000 : 3000;
        const until = Date.now() + timeout;
        let found = consoleText().includes(text);
        while (!found && Date.now() < until) {
          await sleep(100);
          found = consoleText().includes(text);
        }
        checkExpect(text, found, timeout);
      } else {
        throw new Error('未知步骤: ' + raw);
      }
    }
    if (shotCount === 0) await takeShot(args.out);
  } else {
    await sleep(args.wait);
    if (args.click) {
      const [x, y] = String(args.click).split(',').map(Number);
      await clickAt(x, y);
      await sleep(args.clickWait != null ? args.clickWait : Math.min(args.wait, 800));
    }
    for (const spec of args.hold) {
      // --hold KeyD:600 表示按住 KeyD 600 毫秒后松开（可重复传入，按顺序执行）
      const [name, msText] = String(spec).split(':');
      const ms = Number(msText || 300);
      await keyEvent('rawKeyDown', name);
      await sleep(ms);
      await keyEvent('keyUp', name);
      await sleep(120);
    }
    if (args.eval) await evalInPage('arg', args.eval);
    await takeShot(args.out);
  }
  if (summary.shots.length > 0) summary.screenshot = summary.shots[summary.shots.length - 1];
  try { ws.close(); } catch {}
  exitCode = summary.exceptions.length > 0 || !summary.ok ? 1 : 0;
} catch (e) {
  summary.ok = false;
  summary.error = String(e && e.stack || e);
  exitCode = 1;
} finally {
  try { chrome.kill('SIGKILL'); } catch {}
  server.close();
  await sleep(120);
  try { fs.rmSync(profileDir, { recursive: true, force: true }); } catch {}
}
if (summary.exceptions.length > 0) summary.ok = false;
console.log(JSON.stringify(summary, null, 2));
process.exit(exitCode);
