# XML 界面编写规范（AI 精简版）

完整原文：`$ENGINE/doc/ui-system.md`（以它和 `$ENGINE/src/hx/ui/UIManager.hx`、`UIAssets.hx` 的解析逻辑为准）。本文件是给写界面时快速对照用的压缩版。

## 可直接改写的模板

假设文件是 `assets/ui/MainMenu.xml`，宿主是已有容器，通过 `ui.build(host)` 构建，无需图片资源：

```xml
<Box width="360" height="160">
    <Quad left="0" right="0" top="0" bottom="0" color="0x202734"/>
    <Label id="menuTitle" left="20" right="20" top="16" height="32"
           text="主菜单" fontSize="22" color="0xFFFFFF"/>
    <HBox left="20" bottom="20" width="320" height="44" gap="16">
        <Button id="startBtn" width="152" height="44" text="开始" fontSize="18" color="0xFFFFFF"/>
        <Button id="helpBtn" width="152" height="44" text="帮助" fontSize="18" color="0xFFFFFF"/>
    </HBox>
</Box>
```
- 背景节点写在最前面（先添加的先绘制，在下层）。文本直接用 `text` 属性，特殊字符用 XML 转义（`&amp;` 等）。
- `id` 必须合法、唯一、可作 Haxe 字段名（字母开头，字母数字下划线，不要用关键字或已有成员名）；宏会为它生成同名成员。

## 构建入口决定根节点行为

| 入口 | 根节点行为 | 编写要求 |
|---|---|---|
| `ui.build(host)` | 把根属性应用到已有宿主，只创建其子节点 | 根不会改变宿主类型；根写 `VBox` 不能让普通宿主自动纵排。根不要写 `id` |
| `ui.build(host, true)` | 创建根并加入宿主，再构建子树 | 根要用可实例化的容器；需要独立面板时用，并保存返回的根引用 |
| `ui.buildItem(xml.firstElement(), host, ids)` | 直接构建传入元素及其子树 | 单独调用不执行资源扫描与下一帧动画初始化 |

- 在项目里最常用 `UILoadScene` + `@:build(hx.macro.UIBuilder.build("assets/ui/xxx.xml"))`：根节点的属性会应用到场景自身上（`Scene extends Box`，宽高为舞台尺寸），写 `<Box width="100%" height="100%">` 作为根即可铺满。

## 布局选择

| 目标 | 推荐写法 |
|---|---|
| 固定位置 | `x="16" y="12" width="120" height="32"` |
| 撑满父容器 | `left="0" right="0" top="0" bottom="0"` |
| 底部居中 | `centerX="0" bottom="16" width="160" height="40"` |
| 居中且宽占一半 | `centerX="0" centerY="0" width="50%" height="32"` |
| 行列或换行 | `HBox`、`VBox`、`FlowBox`（容器负责排列直接子项） |

- 锚点/百分比会生成 `AnchorLayoutData`。只有当父级已有实例且 `layout == null` 时解析器才会自动给它装 `AnchorLayout`；父级已有排列布局时，不要依赖直接子项的锚点。
- `AnchorLayout` 先算百分比再算锚点；左右同时指定会重算宽度，上下同理。`left` + `centerX` 也会拉伸。每个轴只写表达意图的约束。
- `fill="true"` 不是通用的铺满，拉伸请用 `left/right/top/bottom` 或 `percent`。
- `SplitterBox` 的直接子项用 `size` 或 `percentSize`，不要混用锚点/百分比宽高。

## 常用标签与属性速查（已对照 UIManager 解析器）

数值不写 `px`；布尔用小写 `true`/`false`；颜色写 `0xRRGGBB`（矢量图形里也接受 `#RRGGBB`）。

| 标签 | 属性 |
|---|---|
| 通用 | `id`、`x`、`y`、`width`、`height`、`left`、`right`、`top`、`bottom`、`centerX`、`centerY`、`alpha`、`visible`、`hide`、`scale`、`scaleX`、`scaleY`、`rotation`、`mouseEnabled`、`mouseChildren`、`blendMode`、`colorTransform`（`"0xffffff 0.5"`）、`size`/`percentSize`（分割布局） |
| `Label` | `text`、`fontSize`、`color`、`hAlign`（left/center/right）、`vAlign`（top/center/bottom）、`stroke`（线宽）、`strokeColor` |
| `InputLabel` | `text`、`fontSize`、`color`、`placeholder`、`placeholderColor` |
| `Button` | `text`、`fontSize`、`color`、`src`（皮肤图，按文件名取位图）、`scale9Grid="x y w h"`、`labelOffsetPoint="x y"` |
| `Image` | `src`、`repeat`、`smoothing`、`scale9Grid="x y w h"` |
| `Quad` | `color` |
| `HBox` / `VBox` | `gap`、`fill`；HBox 用 `vAlign`，VBox 用 `hAlign` |
| `FlowBox` | `gap` 或 `gapX`、`gapY` |
| `Stack` | `currentId` |
| `Scroll` / `ListView` | `scrollXEnable`、`scrollYEnable` |
| `BitmapLabel` | `src`（图集名）、`text`、`fontName`、`space`、`hAlign`、`vAlign` |
| `Particle` | `src`（贴图）、`json`（配置名）；或子节点 `<particle-config .../>` |
| `MovieClip` | `src`（图集名）、`fps`、`action`、`repeat`、`smoothing` |
| `Spine` | `src`、`action`、`loop`、`skin`、`timeScale`、`renderFps` |

- 默认属性解析器不会向上调用父类专属解析器；其他组件（`Tree`、`FinderView`、`BreadcrumbBar`、`SplitterBox`、`ContextMenu`、`ListView` 等）需查各自解析器，见 `$ENGINE/doc/`。
- **未知属性会被静默忽略**：不要写 `onClick`、`value`、`size`（在 Label 上）这类没被解析的属性；交互与数据绑定写在 Haxe 里。
- `Label`/`InputLabel` 设置 `autoClear="true"` 时会跳过初始 `text` 赋值。

## 资源、样式和复用

- `UIAssets.parseXml` 递归扫描依赖：`Image`、`Button`、`ImageLoader`、`Particle` 的 `src` 不含冒号时按位图路径加载（如 `src="assets/ui/play.png"`），路径**不会**自动拼接 XML 所在目录。位图按「去目录去扩展名」的文件名查找，`UIManager` 与当前资源包都能命中；不同目录避免同名图片。
- 实测：`<Image src="assets/coin.png" width="72" height="72"/>` 只要文件真实存在于项目的 `assets/coin.png`，构建后就能自动加载显示（无需在 Haxe 里手动 load）；PNG 生成方法见 `recipes.md` 第 10 节。
- 局部预载：`<sound load="true" path="assets/audio/click.mp3"/>`（`buildItem` 会跳过它）；小写资源节点还有 `bitmapData`、`atlas`、`font`、`spine`。
- `style="Theme:primary"` 触发同目录 `Theme.xml` 样式加载，节点显式属性优先；只在样式里出现的图片需另行保证可用。
- `<xml:PlayerPanel id="playerPanel"/>` 扫描同目录 `PlayerPanel.xml`（构建时先查项目的 `moudle.xml` 映射，再查全局/当前包；注意源码拼写是 `moudle`）。被引用文件用可创建的容器作根，避免循环引用。

## 动画

- 首选 `TimelineAnimate`（`<timeline version="1">` + `<track>` + `<key>`），协议与缓动白名单见 `$ENGINE/doc/timeline-animate-design.md`，默认不自动播放（`auto="true"` 才自动播放起始帧）。
- 旧版 UI 过渡动画：`<animate id="fadeIn" target="menuTitle" duration="0.3" delay="0.1"><alpha start="0" end="1"/></animate>` 或 `<animate-group>` 包多个 `animate`；目标在构建时立即查找，`target="this"` 指当前父容器；`auto="false"` 时可在初始化后 `fadeIn.play(true)`。

## XML 矢量绘图（Graphics）

```xml
<Box width="320" height="80">
    <Graphics id="plate" width="100%" height="100%" viewBox="0 0 320 80">
        <Polygon points="12,1 319,1 307,79 1,79" fill="#18212C" stroke="#D9B875" strokeWidth="2"/>
        <Line x1="18" y1="8" x2="300" y2="8" color="#D9B875" thickness="1"/>
    </Graphics>
    <Graphics id="closeIcon" right="16" centerY="0" width="32" height="32"
              viewBox="0 0 24 24" color="0xFFFFFF" strokeWidth="2.4" d="M6 6 L18 18 M18 6 L6 18"/>
</Box>
```
- `viewBox="最小x 最小y 设计宽 设计高"`：使用绝对坐标并希望随容器缩放时指定；固定数值宽高可省略。
- 根节点 `d` 路径支持 `M、L、H、V、Q、C、Z` 及小写相对命令（不是完整 SVG 解析器）。
- 子指令：`Path`（`d`）、`Line`（x1,y1,x2,y2）、`Polyline`/`Polygon`（`points`）、`Rect`/`RoundRect`（x,y,width,height,可选 radius）、`Circle`（cx,cy,r）、`Ellipse`（cx,cy,rx,ry）、`Arc`（cx,cy,r,start,end，角度制）。
- 颜色用 `#RRGGBB` 或 `0xRRGGBB`；子指令可设 `fill`、`stroke`、`strokeWidth`、`alpha`；`none` 关闭；外层 `fillColor` 指定填色、`color` 即 `currentColor`（描边默认色）。
- `points` 中可用 `w`、`h` 表示当前右/下边界，支持紧邻正负偏移，如 `points="1,1 w-12,1 w-1,12 w-1,h-1 1,h-1"`。
- 复用时把带 viewBox 的 Graphics 单独存为同目录 `Close.xml`，用 `<xml:Close width="32" height="32" color="0xFF5555"/>` 引用。

## 常见界面组合（已编译 + 无头运行验证，完整文件见仓库 `examples/ui-kit/`）

```xml
<Box width="100%" height="100%">
	<Quad width="100%" height="100%" color="0x1b2230"/>
	<Label id="titleLabel" left="40" top="24" width="900" height="48" text="XML 组件演示" fontSize="36" color="0xffffff"/>

	<!-- 1. HBox：子项按顺序横排；Button 没写 src 皮肤时只有文字，用 Quad 垫底 -->
	<HBox left="40" top="96" width="720" height="56" gap="16">
		<Quad width="180" height="56" color="0x2f6fed"/>
		<Button id="btnA" width="180" height="56" text="按钮 A" fontSize="22" color="0xffffff"/>
	</HBox>

	<!-- 2. 居中面板：centerX/centerY 相对父容器；子 Quad 100% 撑满 -->
	<Box centerX="0" centerY="0" width="560" height="240">
		<Quad width="100%" height="100%" color="0x243044"/>
		<Label id="panelTitle" left="24" top="20" width="512" height="36" text="居中面板" fontSize="28" color="0xffd166"/>
		<Label id="panelBody" left="24" top="68" width="512" height="120" text="长文本会自动换行。"
		       fontSize="22" color="0xcfd8e3"/>
	</Box>

	<!-- 3. 输入框：用 Quad 垫底 -->
	<Quad left="40" bottom="40" width="360" height="48" color="0x243044"/>
	<InputLabel id="nameInput" left="40" bottom="40" width="360" height="48"
	            text="" placeholder="请输入昵称" fontSize="22" color="0xffffff" placeholderColor="0x8898a8"/>

	<!-- 4. Stack 多页切换：必须写 currentId，每页要有 id 和宽高 -->
	<Stack id="pages" currentId="pageA" right="40" top="96" width="360" height="220">
		<Box id="pageA" width="100%" height="100%">
			<Quad width="100%" height="100%" color="0x1f6f5c"/>
			<Label left="20" top="20" width="320" height="32" text="第一页" fontSize="24" color="0xffffff"/>
		</Box>
		<Box id="pageB" width="100%" height="100%">
			<Quad width="100%" height="100%" color="0x7a4b1f"/>
			<Label left="20" top="20" width="320" height="32" text="第二页" fontSize="24" color="0xffffff"/>
		</Box>
	</Stack>

	<!-- 5. Scroll：直接放带 y 坐标的子项；背景用兄弟 Quad 垫底 -->
	<Quad right="40" bottom="40" width="360" height="180" color="0x243044"/>
	<Scroll id="scroller" right="40" bottom="40" width="360" height="180" scrollYEnable="true" scrollXEnable="false">
		<Box y="0" width="340" height="60">
			<Quad width="340" height="56" color="0x355070"/>
			<Label x="12" y="14" width="300" height="28" text="列表项 1" fontSize="20" color="0xffffff"/>
		</Box>
		<!-- 更多子项按 y="64"、"128" ... 往下排 -->
	</Scroll>

	<!-- 6. 矢量图形 -->
	<Graphics id="closeIcon" right="56" centerY="0" width="64" height="64"
	          viewBox="0 0 24 24" color="0xffffff" strokeWidth="2.4" d="M6 6 L18 18 M18 6 L6 18"/>
	<Graphics id="plate" left="40" top="180" width="280" height="72" viewBox="0 0 280 72">
		<Polygon points="12,1 279,1 267,71 1,71" fill="0x171a20" stroke="0xd9b875" strokeWidth="2"/>
		<Circle cx="38" cy="36" r="14" fill="none" stroke="0xd9b875" strokeWidth="2"/>
		<Rect x="70" y="24" width="160" height="24" radius="6" fill="0x2f6fed"/>
	</Graphics>
</Box>
```
配套 Haxe（`MainView.hx`）：
```haxe
@:build(hx.macro.UIBuilder.build("assets/ui/main.xml"))
class MainView extends UILoadScene {
	override function onLoaded():Void {
		super.onLoaded();
		btnA.addEventListener(hx.events.MouseEvent.CLICK, (_) -> panelTitle.data = "按钮 A 被点击");
		btnB.addEventListener(hx.events.MouseEvent.CLICK, (_) -> {
			pages.currentIndex = (pages.currentIndex + 1) % 2;
			panelTitle.data = "Stack 当前页：" + pages.currentIndex;
		});
	}
}
```
要点（都已实测）：
- `Stack` **不会自动只显示一页**：所有子页默认都可见、后添加的盖在上面；不设 `currentId` 时切换也不生效。写 `currentId="第一页的id"`，并给每页 `id` 和 `width="100%" height="100%"`。
- `Scroll` 没有 XML 的 `backgroundColor` 属性（解析器只认 `scrollXEnable` / `scrollYEnable`），要底色就用兄弟节点 `Quad` 垫底，或代码里设 `scroll.backgroundColor`。
- `Button` 在 XML 里只写 `text` 时背景透明，记得用 `Quad` 垫底或写 `src="assets/ui/btn.png"` 皮肤。
- 居中面板/浮动层用 `centerX="0" centerY="0"`；HUD 角落用 `left/top` 或 `right/top`；百分比宽高要求父容器尺寸明确（这里父 `Box` 写了固定宽高）。

## AI 交付前自查

- [ ] XML 只有一个根、标签闭合、属性已转义；根与真实构建入口匹配（`UILoadScene` 用 `<Box width="100%" height="100%">`）。
- [ ] 文本用 `text` + `fontSize`，没有用 `value`、`size` 或在按钮里嵌套 `<Text>`。
- [ ] 每层都能解释宽高来源与定位方式，未混用冲突的布局数据（同一轴不要同时写 `left` 和 `centerX` 等拉伸组合）。
- [ ] 资源路径、大小写、样式、子布局都能在项目文件里找到，未虚构图片/图集/字体。
- [ ] 原有 `id`、组件类型、资源路径、绑定仍可访问；动画目标已先创建或允许前向引用（timeline）。
- [ ] 没把 `onClick` 等未确认事件属性写进 XML；新属性要么在上表，要么已在 UIManager/项目扩展中找到解析依据。
