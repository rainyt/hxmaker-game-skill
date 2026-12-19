#!/usr/bin/env bash
# 检查 hxmaker 游戏开发环境，并输出引擎源码与后端路径
set -u
fail=0

say() { printf '%s\n' "$*"; }

check_cmd() {
	if command -v "$1" >/dev/null 2>&1; then
		say "[ok] $1 ($(command -v "$1"))"
	else
		say "[缺失] 未找到 $1"
		fail=1
	fi
}

check_cmd haxe
check_cmd haxelib
check_cmd node

if command -v haxe >/dev/null 2>&1; then
	say "     haxe 版本: $(haxe --version 2>/dev/null)"
fi
if command -v node >/dev/null 2>&1; then
	say "     node 版本: $(node -v 2>/dev/null)"
	# verify.mjs 依赖 Node 22+ 的内置 WebSocket
	node -e 'process.exit(typeof WebSocket === "function" ? 0 : 1)' 2>/dev/null || say "[提示] 当前 Node 不支持内置 WebSocket，verify.mjs 需要 Node 22+"
fi

ENGINE=""
BACKEND=""
if command -v haxelib >/dev/null 2>&1; then
	ENGINE="$(haxelib libpath hxmaker 2>/dev/null | head -1 | tr -d '\r')"
	BACKEND="$(haxelib libpath hxmaker-openfl 2>/dev/null | head -1 | tr -d '\r')"
	if [ -n "$ENGINE" ] && [ -d "$ENGINE/src/hx" ]; then
		say "[ok] hxmaker 源码: $ENGINE"
		[ -d "$ENGINE/doc" ] && say "     引擎文档: $ENGINE/doc"
	else
		say "[缺失] haxelib 中未找到可用的 hxmaker（haxelib libpath hxmaker 为空）"
		fail=1
	fi
	if [ -n "$BACKEND" ] && [ -d "$BACKEND/src/hx" ]; then
		say "[ok] hxmaker-openfl 后端: $BACKEND"
	else
		say "[缺失] haxelib 中未找到可用的 hxmaker-openfl"
		fail=1
	fi

	LIBS="$(haxelib list 2>/dev/null)"
	for lib in openfl lime actuate vector-math openfl-glsl; do
		if printf '%s\n' "$LIBS" | grep -qE "^${lib}:"; then
			say "[ok] haxelib 依赖: $lib"
		else
			say "[缺失] haxelib 依赖: $lib"
			fail=1
		fi
	done
fi

# 检查 Chrome（无头验证用）
CHROME=""
for c in "${CHROME_PATH:-}" "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
	"/Applications/Chromium.app/Contents/MacOS/Chromium" "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" \
	"/usr/bin/google-chrome" "/usr/bin/google-chrome-stable" "/usr/bin/chromium" "/usr/bin/chromium-browser"; do
	if [ -n "$c" ] && [ -x "$c" ]; then CHROME="$c"; break; fi
done
if [ -n "$CHROME" ]; then
	say "[ok] 无头浏览器: $CHROME"
else
	say "[提示] 未找到 Chrome/Chromium/Edge，verify.sh 需要设置 CHROME_PATH"
fi

if [ "$(uname -s)" = "Darwin" ] && [ "$(uname -m)" = "arm64" ] && [ -n "$ENGINE" ]; then
	LIME_DIR="$(haxelib libpath lime 2>/dev/null | head -1 | tr -d '\r')"
	if [ -f "$LIME_DIR/ndll/Mac64/lime.ndll" ] && ! file "$LIME_DIR/ndll/Mac64/lime.ndll" 2>/dev/null | grep -q 'arm64'; then
		say "[提示] 当前 lime 原生库为 x86_64，build.sh 会自动改用 arch -x86_64 运行构建"
	fi
fi

if [ -n "$ENGINE" ]; then
	say ""
	say "ENGINE=$ENGINE"
	say "BACKEND=$BACKEND"
fi
exit "$fail"
