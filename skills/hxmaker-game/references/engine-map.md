# 引擎资料地图

引擎根目录：`ENGINE=$(haxelib libpath hxmaker | head -1)`；后端：`BACKEND=$(haxelib libpath hxmaker-openfl | head -1)`。
查 API 的最短路径：`bash <skill>/scripts/api-lookup.sh <类名> [成员关键字]`（列出源码里的公开声明，类名支持模糊匹配）；或直接 `grep -n "public var\|public function" "$ENGINE/src/hx/<包>/<类>.hx"`。

## 官方文档（`$ENGINE/doc/`）

| 文档 | 主题 |
| --- | --- |
| `index.md`、`getting-started.md` | 文档索引、安装、Hello World |
| `architecture.md` | 引擎架构、生命周期、事件、显示树 |
| `display-objects.md`、`text.md`、`button.md` | Image/Quad/Graphics/Sprite、Label/BitmapLabel/InputLabel、Button |
| `containers-and-layout.md` | Box/HBox/VBox/FlowBox/Stack、AnchorLayout 等布局 |
| `scroll-and-list.md`、`tree.md`、`finder-view.md` | Scroll、ListView、Tree、FinderView |
| `ui-system.md` | XML UI 规范（AI 必读，本文 `ui-xml.md` 的来源） |
| `assets.md` | 资源加载（注意示例部分过时，见 `pitfalls.md`） |
| `animation.md`、`timeline-animate-design.md` | MovieClip/Spine/Particle；TimelineAnimate 协议 |
| `scene-management.md`、`procedure.md` | Scene/SceneManager；Procedure 流程系统 |
| `advanced.md`、`astc.md` | 混合模式、滤镜、批处理、自定义后端；ASTC 压缩纹理 |
| `cli-tools.md` | `hxmaker` CLI 工具 |
| `3d-direct.md`、`3d-model.md`、`3d-lighting.md` | 3D 主场景直绘、GLB 模型与骨骼动画、光照阴影 |

`$ENGINE/docs/`（进阶专题）：`Spine资源加载.md`、`通用右键菜单.md`、`面包屑导航栏.md`、`Tab焦点切换.md`、`input-label-overflow.md`、`ASTC.md`。

## 源码包地图（`$ENGINE/src/hx/`）

| 包 | 内容 |
| --- | --- |
| `core` | `Hxmaker`（引擎入口、`topView`、`setScene3D`）、`IEngine` / `IEngine3D` |
| `display` | 全部 2D 显示对象：`DisplayObject`、`DisplayObjectContainer`、`Stage`、`Box`、`HBox`、`VBox`、`FlowBox`、`Stack`、`Sprite`、`Scene`、`UILoadScene`、`Label`、`Image`、`Quad`、`Button`、`Graphics`、`Scroll`、`ListView`、`Tree`、`FinderView`、`BreadcrumbBar`、`ContextMenu`、`Splitter`/`SplitterBox`、`InputLabel`、`BitmapLabel`、`ImageLoader`、`MovieClip`、`Particle`、`Spine`、`FPS`、`TextFormat`、`HorizontalAlign`、`VerticalAlign`、`BlendMode`、`EventDispatcher`、`graphics/`（GraphicsPath、XmlGraphics 等） |
| `events` | `Event`、`MouseEvent`、`KeyboardEvent`、`Keyboard`、`TouchEvent`、`FutureErrorEvent` 等 |
| `assets` | `Assets`、`AssetObject`、`Future`、`BitmapDataFuture`、`TextureAtlasFuture`、`JsonFuture`、`UIAssetsFuture` 等；`astc/` |
| `ui` | `UIManager`（全局资源与 XML 属性解析）、`UIAssets`（XML 构建与资源扫描）、`UIAnimate`、`UIAnimateGroup` |
| `macro` | `UIBuilder`（`@:build` 生成 id 字段）、`UIMoudle`、`MacroTools`、`AutoImport` 等（注意 `marco` 是另一个包，存放 ASTC 宏） |
| `layout` | `AnchorLayout`、`AnchorLayoutData`、`HorizontalLayout`、`VerticalLayout`、`FlowLayout`、`SplitterLayout`、`VirtualVerticalLayout`、`VirtualHorizontalLayout`、`VirtualFlowLayout`、`LayoutData` |
| `procedure` | `IProcedure`、`ProcedureBase`、`ProcedureManager` |
| `timeline` | `TimelineAnimate`、`TimelineData`、`TimelineParser`、`TimelineManager`、`TimelineEasing` |
| `utils` | `Timer`、`SceneManager`、`SoundManager`、`Storage`、`KeyboardTools`、`DisplayTools`、`MathUtils`、`ColorUtils`、`StringTools`、`ContextStats`、`ObjectPool` |
| `geom` | `Point`、`Rectangle`、`Matrix`、`ColorTransform`、`Matrix3D`、`Vector3D` 等；**引擎用这套，不是 openfl.geom** |
| `filters`、`particle`、`media` | 滤镜；粒子数据属性；声音变换 |
| `providers`、`formats`、`tools` | 文本提供者接口；glTF 等格式；ASTC 工具 |
| `display3d`、`geometry3d`、`material3d`、`light`、`render3d`、`effect3d`、`animation3d` | 3D 主场景相关（需 `-Dhxmaker_3d`） |

OpenFL 后端（`$BACKEND/src/hx/`）：`core/HxmakerApplication.hx`（`init(mainClasses, w, h)`）、`core/Engine.hx`（主循环、输入、渲染调度）、`core/Storage` 相关的 `OpenFLStorage.hx`、`core/Render.hx`、`core/OpenFlBitmapData.hx` 等。

## 可参考的示例（`$ENGINE/samples/`）

- `samples/3d/direct/`：3D 直绘 + GLB 模型 + 光照的完整示例（`project.xml`、`Source/*.hx`）。
- `samples/breadcrumb-bar/`、`samples/context-menu/`、`samples/graphics/`：带源码的 2D 高级组件示例。
- 其余 `samples/2d/*`、`samples/3d/*` 目录里多为 `Export/` 构建产物，源码不完整，不要当作参考代码。
- 桌面工具方向的完整 AI 规范（登录、启动链、XML 外壳示例）在 `hxmaker-gui-editor/docs/HXMAKER_AI_TOOL_GUIDE.md`（另一个仓库，本技能未依赖它）。
