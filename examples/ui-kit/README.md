# XML 组件演示

用一份 `assets/ui/main.xml` 演示本技能记录的 XML 写法（已编译并用无头 Chrome 验证初始画面与点击后画面）：

- `HBox` + `Quad` + `Button`：等宽块与透明背景按钮（按钮没有 `src` 皮肤时只有文字，用 `Quad` 垫底）。
- `Box` 居中面板：`centerX="0" centerY="0"`，内部 `Quad width="100%" height="100%"` 撑满并作为文字底色，`Label` 自动换行。
- `InputLabel`：`placeholder`、`placeholderColor`，同样用 `Quad` 垫底。
- `Stack` 两页切换：**必须写 `currentId="pageA"` 并且每页带 `id` 与 `width="100%" height="100%"`**，否则所有页都会显示、最后添加的盖在最上面。
- `Scroll` 滚动容器：直接放若干带 `y` 的 `Box` 子项；XML 不支持给 Scroll 设背景色，用垫底的 `Quad`。
- `Graphics` 矢量：`d` 路径图标 + `viewBox` 下的 `Polygon`/`Circle`/`Rect`。
- `Source/ui/MainView.hx`：`UILoadScene` + `@:build(UIBuilder.build(...))`，`onLoaded()` 里给 `btnA`/`btnB` 绑定点击事件，`btnB` 切换 Stack 当前页与标题。

![preview](preview.png)

## 构建与无头验证

```bash
S=~/.claude/skills/hxmaker-game/scripts
bash "$S/build.sh" .
bash "$S/verify.sh" . --out shot.png --wait 600
bash "$S/verify.sh" . --out shot2.png --wait 400 --click 348,83   # 点击「按钮 B」，Stack 切到第二页、标题变化
```
设计分辨率 1920×1080、窗口 1280×720，缩放比 0.6667；按钮 B 设计坐标约 (522,124)。
