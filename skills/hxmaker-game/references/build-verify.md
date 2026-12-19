# 构建与无头验证

## 构建

```bash
bash <skill>/scripts/build.sh <项目目录>        # 默认 html5；输出到 <项目目录>/Export/html5/bin
```
- 脚本实际在项目目录执行 `haxelib run openfl build project.xml html5`，完整日志写入 `<项目目录>/.hxmaker-build.log`，失败时打印抽取后的关键错误行。
- 在 Apple Silicon 上若检测到 lime 原生库是 x86_64（报 `Could not find NekoAPI interface` 或 `incompatible architecture`），脚本会自动改用 `arch -x86_64` 重试一次。
- 成功输出：`[成功] 编译完成，输出目录: .../Export/html5/bin`，退出码 0。
- 也可以手动运行：`cd <项目目录> && arch -x86_64 haxelib run openfl build project.xml html5`（架构不需要时去掉 `arch -x86_64`）。
- 不要用 `lime test html5`（它会启动可见窗口/浏览器）；无头验证用 `verify.sh`。

### 常见编译错误怎么修

| 报错 | 原因与处理 |
| --- | --- |
| `Unknown identifier : xxx` | 未 import 或字段名写错。查 `$ENGINE/src` 或对照 `api-quickref.md`（例如 `Timer` 要 `import hx.utils.Timer;`，`KeyboardTools` 在 `hx.utils`，`Keyboard` 在 `hx.events`） |
| `hx.display.Quad has no field xxx` | 字段不在该类上：`Quad` 是纯色矩形，没有 `color`（用 `data`）或 `mouseClickEnabled`（用 `Box`） |
| `Type not found : xxx` | import 路径不对；引擎类型在 `hx.*`，不是 `openfl.*` / `flash.*` |
| 宏读取 XML 报找不到文件 | 构建时工作目录不在项目根目录，或 `assets/ui/xxx.xml` 路径与宏参数不一致 |
| `File not found` / 资源 404（运行时） | `assets/` 下文件缺失或大小写不一致；`project.xml` 的 `<assets path="assets" rename="assets" .../>` 被改坏 |
| `Could not find NekoAPI interface` / `incompatible architecture` | 本机 lime 原生库架构不匹配，见上（脚本已自动重试） |

## 无头验证

```bash
bash <skill>/scripts/verify.sh <项目目录> --out shot.png --wait 2500
```
脚本（`verify.mjs`，Node 22+）做四件事：起本地静态服务器托管 `Export/html5/bin` → 启动无头 Chrome（`--headless=new`）打开页面 → 收集 console、未捕获异常、失败请求 → 截图保存 PNG。

常用参数：
| 参数 | 说明 |
| --- | --- |
| `--out <路径>` | 截图输出路径（默认 `<项目目录>/verify.png`） |
| `--wait <毫秒>` | 页面加载后等待多久再截图（默认 2000；有资源加载/定时器时加大） |
| `--width <n>` `--height <n>` | 窗口 CSS 像素（默认 1280×720）。设计分辨率 1920×1080 时缩放比 0.6667，点击坐标 = 设计坐标 × 0.6667 |
| `--click X,Y` | 先等待再在 (X,Y) 派发一次鼠标左键点击，然后截图。可用来验证按钮回调 |
| `--click-wait <毫秒>` | 点击后再等多久截图（默认 `min(--wait, 800)`）。验证“点击后经过一段时间”的状态变化时加它，如点击开始后等 3000ms 看结算界面 |
| `--hold Key:毫秒` | 按住某个键指定毫秒后松开（可重复传入，按顺序执行）。键名：`KeyA`…`KeyZ`、`Digit0`…`Digit9`、`ArrowLeft/Right/Up/Down`、`Space`、`Enter`、`Escape` 等。用于验证键盘控制，如 `--hold KeyD:600` |
| `--eval "<js>"` | 在页面里求值一个表达式，结果放在输出的 `evalResult` |
| `--query "?a=1"` | 追加到 URL 的查询串 |
| `--scale <n>` | devicePixelRatio（默认 1） |
| `--dir <目录>` | 直接指定 html5 产物目录（一般用不到） |

输出是 JSON：
```json
{
  "url": "http://127.0.0.1:xxxxx/index.html",
  "screenshot": "/abs/path/shot.png",
  "console": [{"type":"log","text":"...HXMAKER init..."}],
  "exceptions": [],
  "failedRequests": [],
  "evalResult": null,
  "ok": true
}
```
- `ok: true` 且 `exceptions` 为空、`failedRequests` 为空 = 运行时没有报错、没有 404。
- `[HXMAKER] init, ...`、`[HXMAKER] size changed, ...` 以及 OpenFL 的 `apple-mobile-web-app-capable is deprecated` 警告是正常输出，可忽略。
- 你自己的 `trace()`（含 `haxe.Log.trace` 输出的文件:行号前缀）会出现在 `console` 里——验证流程时可以在关键分支 `trace("OK: xxx")`，再检查 `console`。
- 截图之后必须用 Read 工具查看 PNG，确认画面元素、文本、位置、交互后状态是否符合需求；**不要只看 `ok: true` 就交差**。
- 验证交互：例如按钮在设计坐标 (48,168)-(268,232) 之间，1280×720 窗口下点击 `--click 105,133`；点击后的画面变化（文字/分数变化）应从截图里看到。
- 需要更复杂的交互（多次点击、拖拽）时：可以把关键逻辑写进游戏里用 `trace` 输出状态，再检查 `console`；也可以在本脚本基础上增加 CDP 步骤（`Input.dispatchMouseEvent`、`Input.dispatchKeyEvent`）。
- 无头 Chrome 走软件渲染，帧率较低，按键按住的实际位移会比真机小，只用来确认输入与逻辑已生效，不要用它测帧率。
- 找不到 Chrome 时设置环境变量：`CHROME_PATH=/path/to/chrome bash verify.sh ...`。

## 环境检查

```bash
bash <skill>/scripts/env-check.sh
```
输出 `[ok]` 项和 `ENGINE=...`、`BACKEND=...` 两行。它会检查 haxe/haxelib/node、hxmaker 与 hxmaker-openfl 的 libpath、openfl/lime/actuate/vector-math/openfl-glsl 依赖、无头浏览器；若本机 lime 是 x86_64 会给出提示。退出码非 0 表示缺少核心依赖。
