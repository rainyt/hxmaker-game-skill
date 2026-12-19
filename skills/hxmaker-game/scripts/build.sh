#!/usr/bin/env bash
# 编译 hxmaker 项目（默认 html5 目标）
# 用法: build.sh [项目目录=.] [目标=html5]
set -uo pipefail

PROJECT_DIR="${1:-.}"
TARGET="${2:-html5}"
if [ ! -f "$PROJECT_DIR/project.xml" ]; then
	echo "未找到 $PROJECT_DIR/project.xml，请传入项目目录" >&2
	exit 2
fi
PROJECT_DIR="$(cd "$PROJECT_DIR" && pwd)"
LOG="$PROJECT_DIR/.hxmaker-build.log"

run_build() {
	( cd "$PROJECT_DIR" && "$@" ) > "$LOG" 2>&1
}
# 运行 haxelib run openfl build，优先直接用当前架构
build_once() {
	run_build haxelib run openfl build project.xml "$TARGET"
}

cd "$PROJECT_DIR" || exit 2
echo "编译 $PROJECT_DIR (目标 $TARGET)..."
build_once
code=$?

# Apple Silicon 上若 lime 原生库只有 x86_64，则回退到 Rosetta 重试一次
if [ "$code" -ne 0 ] && grep -q 'incompatible architecture\|Could not find NekoAPI interface' "$LOG" 2>/dev/null && command -v arch >/dev/null 2>&1; then
	echo "[提示] 检测到 lime 原生库架构不匹配，改用 arch -x86_64 重试..."
	run_build arch -x86_64 haxelib run openfl build project.xml "$TARGET"
	code=$?
fi

if [ "$code" -eq 0 ]; then
	echo "[成功] 编译完成，输出目录: $PROJECT_DIR/Export/$TARGET/bin"
	echo "完整日志: $LOG"
	exit 0
fi

echo "[失败] 编译未通过，以下为关键错误（完整日志: ${LOG}）:" >&2
# 抽取 Haxe 编译错误与常见异常行
ERRORS="$(grep -nE 'characters [0-9]+-[0-9]+ ?:|Unknown identifier|Type not found|has no field|Missing ;|Unexpected|Uncaught exception|Error:|error:' "$LOG" | grep -v '^.*Called from' | head -40)"
if [ -n "$ERRORS" ]; then
	printf '%s\n' "$ERRORS" >&2
else
	tail -20 "$LOG" >&2
fi
exit "$code"
