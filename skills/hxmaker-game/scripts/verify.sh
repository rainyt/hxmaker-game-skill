#!/usr/bin/env bash
# 无头验证：启动本地静态服务器，用无头 Chrome 打开 html5 构建产物，
# 截图并收集 console / 未捕获异常 / 失败请求。
# 用法: verify.sh [项目目录=.] [--out 截图.png] [verify.mjs 的其他参数...]
#   verify.mjs 参数: --wait 2000 --width 1280 --height 720 --scale 1 --click X,Y --click-wait 800 --hold KeyD:600 --query "?a=1" --eval "js"
set -euo pipefail

PROJECT_DIR="."
if [ $# -gt 0 ] && [ -d "$1" ]; then
	PROJECT_DIR="$1"
	shift
fi
if [ ! -f "$PROJECT_DIR/project.xml" ] && [ ! -d "$PROJECT_DIR/Export/html5/bin" ]; then
	echo "未找到项目 ${PROJECT_DIR}（需要 project.xml 或 Export/html5/bin）" >&2
	exit 2
fi
PROJECT_DIR="$(cd "$PROJECT_DIR" && pwd)"
BIN_DIR="$PROJECT_DIR/Export/html5/bin"
if [ ! -f "$BIN_DIR/index.html" ]; then
	echo "未找到 $BIN_DIR/index.html，请先运行 build.sh \"$PROJECT_DIR\"" >&2
	exit 2
fi

OUT="$PROJECT_DIR/verify.png"
ARGS=()
while [ $# -gt 0 ]; do
	case "$1" in
		--out)
			OUT="$2"
			shift 2
			;;
		*)
			ARGS+=("$1")
			shift
			;;
	esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if ! command -v node >/dev/null 2>&1; then
	echo "需要 node 来运行无头验证（需要 Node 22+）" >&2
	exit 2
fi
node "$SCRIPT_DIR/verify.mjs" --dir "$BIN_DIR" --out "$OUT" ${ARGS[@]+"${ARGS[@]}"}
