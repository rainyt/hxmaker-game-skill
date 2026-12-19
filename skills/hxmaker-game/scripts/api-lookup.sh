#!/usr/bin/env bash
# 查引擎源码里的公开 API 声明（比翻文档快，且与当前源码一致）
# 用法: api-lookup.sh <类名> [成员关键字]
#   api-lookup.sh Label            列出 hx/display/Label.hx 的公开成员
#   api-lookup.sh Label stroke     只找 Label 里名字含 stroke 的成员
#   api-lookup.sh Assets load      类名支持模糊匹配（找不到同名文件时按文件名包含匹配）
set -uo pipefail

NAME="${1:-}"
KEY="${2:-}"
if [ -z "$NAME" ]; then
	echo "用法: $(basename "$0") <类名> [成员关键字]" >&2
	exit 1
fi

ENGINE="$(haxelib libpath hxmaker 2>/dev/null | head -1 | tr -d '\r')"
SRC="$ENGINE/src/hx"
if [ ! -d "$SRC" ]; then
	echo "未找到 hxmaker 源码（haxelib libpath hxmaker = ${ENGINE:-空}）" >&2
	exit 2
fi

FILES="$(find "$SRC" -name "$NAME.hx" 2>/dev/null | sort)"
if [ -z "$FILES" ]; then
	FILES="$(find "$SRC" -iname "*${NAME}*.hx" 2>/dev/null | sort | head -10)"
fi
if [ -z "$FILES" ]; then
	echo "未找到匹配 ${NAME} 的类文件。可以试关键字搜索:" >&2
	echo "  grep -rn --include='*.hx' '${NAME}' \"$SRC\" | head -20" >&2
	exit 1
fi

count=0
while IFS= read -r f; do
	[ -z "$f" ] && continue
	count=$((count + 1))
	[ "$count" -gt 10 ] && { echo "...（更多文件已省略）"; break; }
	echo "== ${f#$ENGINE/src/}"
	decl="$(grep -nE '^[[:space:]]*(@:keep|@:access|@:build)?[[:space:]]*(class|enum abstract|enum|interface|typedef)[[:space:]]' "$f" | head -2)"
	[ -n "$decl" ] && printf '%s\n' "$decl"
	if [ -n "$KEY" ]; then
		grep -nE "^\s*(public |override public |static public |public static |function on[A-Z]|var [A-Z_]+\()" "$f" | grep -i -- "$KEY" | head -60
	else
		grep -nE "^\s*(public |override public |static public |public static |function on(StageInit|Update|Init|AddToStage|RemoveFromStage|Loaded|Load)\b)" "$f" | head -80
	fi
done <<< "$FILES"
