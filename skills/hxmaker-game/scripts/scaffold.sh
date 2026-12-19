#!/usr/bin/env bash
# 创建新的 hxmaker 游戏项目
# 用法: scaffold.sh <ProjectName> [父目录=.] [设计宽=1920] [设计高=1080]
set -euo pipefail

NAME="${1:-}"
PARENT="${2:-.}"
WIDTH="${3:-1920}"
HEIGHT="${4:-1080}"

if [ -z "$NAME" ]; then
	echo "用法: $(basename "$0") <ProjectName> [父目录=.] [设计宽=1920] [设计高=1080]" >&2
	exit 1
fi
if ! printf '%s' "$NAME" | grep -qE '^[A-Za-z][A-Za-z0-9_]*$'; then
	echo "项目名只能包含字母、数字、下划线，且以字母开头: $NAME" >&2
	exit 1
fi
case "$WIDTH" in ''|*[!0-9]*) echo "设计宽必须是正整数: $WIDTH" >&2; exit 1 ;; esac
case "$HEIGHT" in ''|*[!0-9]*) echo "设计高必须是正整数: $HEIGHT" >&2; exit 1 ;; esac

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE="$SCRIPT_DIR/../assets/project-template"
DEST="$PARENT/$NAME"
PKG="$(printf '%s' "$NAME" | tr '[:upper:]' '[:lower:]')"

if [ -e "$DEST" ]; then
	echo "目标目录已存在，未覆盖: $DEST" >&2
	exit 1
fi
mkdir -p "$PARENT"
cp -R "$TEMPLATE" "$DEST"

replace_in_file() {
	local expr="$1" file="$2"
	sed "$expr" "$file" > "$file.tmp" && mv "$file.tmp" "$file"
}
replace_in_file "s/{{PROJECT_NAME}}/$NAME/g" "$DEST/project.xml"
replace_in_file "s/{{PROJECT_NAME}}/$NAME/g" "$DEST/AGENTS.md"
replace_in_file "s/{{PACKAGE_NAME}}/$PKG/g" "$DEST/project.xml"
replace_in_file "s/init(GameStage, 1920, 1080)/init(GameStage, $WIDTH, $HEIGHT)/" "$DEST/Source/Main.hx"
# 竖屏设计时把预览窗口也换成竖屏，保持与设计比例一致
if [ "$WIDTH" -lt "$HEIGHT" ]; then
	replace_in_file 's/<window width="1280" height="720" /<window width="720" height="1280" /' "$DEST/project.xml"
fi

echo "已创建项目: $DEST"
if [ "$WIDTH" -lt "$HEIGHT" ]; then echo "  project.xml            OpenFL 项目配置（预览窗口 720x1280，可改窗口尺寸）"; else echo "  project.xml            OpenFL 项目配置（预览窗口 1280x720，可改窗口尺寸）"; fi
echo "  Source/Main.hx         入口，设计分辨率 ${WIDTH}x${HEIGHT}"
echo "  Source/GameStage.hx    主舞台（onStageInit / onUpdate）"
echo "  Source/ui/MainView.hx  XML 绑定界面"
echo "  assets/ui/main.xml     界面布局（运行时路径 assets/ui/main.xml）"
echo "  AGENTS.md              项目开发约定（可提交到 Git）"
echo ""
echo "下一步:"
echo "  bash \"$SCRIPT_DIR/build.sh\" \"$DEST\""
echo "  bash \"$SCRIPT_DIR/verify.sh\" \"$DEST\" --out \"$DEST/verify.png\""
