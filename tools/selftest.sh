#!/usr/bin/env bash
# 技能自检：在临时目录跑通 环境检查 → 脚手架 → 编译 → 无头验证（点击、按住按键）→ 示例项目
# 用法: bash tools/selftest.sh
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
S="$ROOT/skills/hxmaker-game/scripts"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/hxmaker-skill-selftest.XXXXXX")"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

pass=0
fail=0
ok() { echo "[通过] $*"; pass=$((pass + 1)); }
bad() { echo "[失败] $*"; fail=$((fail + 1)); }

echo "== 1. 环境检查 =="
bash "$S/env-check.sh" > "$TMP/env.log" 2>&1
if [ $? -eq 0 ]; then ok "env-check"; else bad "env-check"; cat "$TMP/env.log"; fi
grep -E '^ENGINE=' "$TMP/env.log" || true

echo "== 2. 脚手架 =="
if bash "$S/scaffold.sh" SelfTest "$TMP" 1280 720 > "$TMP/scaffold.log" 2>&1 && [ -f "$TMP/SelfTest/project.xml" ] && [ -f "$TMP/SelfTest/assets/ui/main.xml" ] && [ -f "$TMP/SelfTest/AGENTS.md" ]; then
	ok "scaffold 生成项目文件"
else
	bad "scaffold"; cat "$TMP/scaffold.log"
fi
if grep -q '{{' "$TMP/SelfTest/project.xml" "$TMP/SelfTest/Source/Main.hx" "$TMP/SelfTest/AGENTS.md"; then
	bad "模板占位符未全部替换"
else
	ok "模板占位符已替换"
fi

echo "== 3. 编译 html5 =="
if bash "$S/build.sh" "$TMP/SelfTest" > "$TMP/build.log" 2>&1 && [ -f "$TMP/SelfTest/Export/html5/bin/index.html" ]; then
	ok "build 成功并产出 index.html"
else
	bad "build"; tail -20 "$TMP/build.log"
	echo "自检中止"; exit 1
fi

echo "== 4. 无头验证（初始画面） =="
if bash "$S/verify.sh" "$TMP/SelfTest" --out "$TMP/initial.png" --wait 1200 > "$TMP/verify-initial.json" 2>&1 && grep -q '"ok": true' "$TMP/verify-initial.json" && [ -s "$TMP/initial.png" ]; then
	ok "初始画面验证通过（ok=true，截图已生成）"
else
	bad "初始画面验证"; cat "$TMP/verify-initial.json"
fi

echo "== 5. 无头验证（点击按钮后得分变化） =="
# 设计分辨率 1280x720、窗口 1280x720，缩放 1:1；按钮在 (48,168)-(268,232)
if bash "$S/verify.sh" "$TMP/SelfTest" --out "$TMP/clicked.png" --wait 400 --click 158,200 > "$TMP/verify-click.json" 2>&1 && grep -q '"ok": true' "$TMP/verify-click.json"; then
	if cmp -s "$TMP/initial.png" "$TMP/clicked.png"; then
		bad "点击后截图没有变化（按钮回调可能未触发）"
	else
		ok "点击按钮后画面发生变化"
	fi
else
	bad "点击验证"; cat "$TMP/verify-click.json"
fi

echo "== 6. 示例项目 catch-game（编译 + 按键移动） =="
if bash "$S/build.sh" "$ROOT/examples/catch-game" > "$TMP/example-build.log" 2>&1; then
	ok "示例项目编译成功"
	bash "$S/verify.sh" "$ROOT/examples/catch-game" --out "$TMP/game-idle.png" --wait 900 > "$TMP/game-idle.json" 2>&1 || true
	bash "$S/verify.sh" "$ROOT/examples/catch-game" --out "$TMP/game-hold.png" --wait 300 --hold KeyD:800 > "$TMP/game-hold.json" 2>&1 || true
	if grep -q '"ok": true' "$TMP/game-idle.json" && grep -q '"ok": true' "$TMP/game-hold.json"; then
		if cmp -s "$TMP/game-idle.png" "$TMP/game-hold.png"; then
			bad "示例项目：按住按键后画面没有变化"
		else
			ok "示例项目无头运行正常，按键输入生效"
		fi
	else
		bad "示例项目无头验证"; grep -h 'exceptions' -A2 "$TMP/game-idle.json" "$TMP/game-hold.json" | head
	fi
else
	bad "示例项目编译"; tail -10 "$TMP/example-build.log"
fi

echo "== 7. 示例项目 ui-kit（XML 组件 + 点击切换 Stack） =="
if bash "$S/build.sh" "$ROOT/examples/ui-kit" > "$TMP/uikit-build.log" 2>&1; then
	ok "ui-kit 编译成功"
	bash "$S/verify.sh" "$ROOT/examples/ui-kit" --out "$TMP/uikit-a.png" --wait 600 > "$TMP/uikit-a.json" 2>&1 || true
	bash "$S/verify.sh" "$ROOT/examples/ui-kit" --out "$TMP/uikit-b.png" --wait 400 --click 348,83 > "$TMP/uikit-b.json" 2>&1 || true
	if grep -q '"ok": true' "$TMP/uikit-a.json" && grep -q '"ok": true' "$TMP/uikit-b.json"; then
		if cmp -s "$TMP/uikit-a.png" "$TMP/uikit-b.png"; then
			bad "ui-kit：点击按钮 B 后画面没有变化"
		else
			ok "ui-kit 无头运行正常，点击按钮切换页面生效"
		fi
	else
		bad "ui-kit 无头验证"; grep -h 'exceptions' -A2 "$TMP/uikit-a.json" "$TMP/uikit-b.json" | head
	fi
else
	bad "ui-kit 编译"; tail -10 "$TMP/uikit-build.log"
fi

echo "== 8. 示例项目 snake（XML 浮层 + 点击开始 + 进食 + 结算） =="
if bash "$S/build.sh" "$ROOT/examples/snake" > "$TMP/snake-build.log" 2>&1; then
	ok "snake 编译成功"
	bash "$S/verify.sh" "$ROOT/examples/snake" --out "$TMP/snake-menu.png" --wait 900 > "$TMP/snake-menu.json" 2>&1 || true
	bash "$S/verify.sh" "$ROOT/examples/snake" --out "$TMP/snake-play.png" --wait 200 --click 640,454 --click-wait 800 > "$TMP/snake-play.json" 2>&1 || true
	bash "$S/verify.sh" "$ROOT/examples/snake" --out "$TMP/snake-over.png" --wait 200 --click 640,454 --click-wait 2600 > "$TMP/snake-over.json" 2>&1 || true
	if grep -q '"ok": true' "$TMP/snake-menu.json" && grep -q '"ok": true' "$TMP/snake-play.json" && grep -q 'SNAKE_EAT: 10' "$TMP/snake-play.json"; then
		ok "snake 开始界面正常，点击开始后蛇吃到金币得 10 分"
	else
		bad "snake 开始/进行中状态"; grep -h 'exceptions' -A2 "$TMP/snake-menu.json" "$TMP/snake-play.json" | head
	fi
	if grep -q '"ok": true' "$TMP/snake-over.json" && grep -q 'SNAKE_GAME_OVER: 10' "$TMP/snake-over.json"; then
		ok "snake 撞墙后进入游戏结束并输出结算分数"
	else
		bad "snake 游戏结束状态"; grep -h 'exceptions' -A2 "$TMP/snake-over.json" | head
	fi
else
	bad "snake 编译"; tail -10 "$TMP/snake-build.log"
fi

echo "== 9. 示例项目 starcore（完整游戏：主流程 + 结算流程场景） =="
if bash "$S/build.sh" "$ROOT/examples/starcore" > "$TMP/starcore-build.log" 2>&1; then
	ok "starcore 编译成功"
	( cd "$ROOT/examples/starcore" && bash "$S/verify.sh" . --query "?speed=3" --steps-file verify-scenario.txt --out "$TMP/starcore-main-last.png" ) > "$TMP/starcore-main.json" 2>&1 || true
	if grep -q '"ok": true' "$TMP/starcore-main.json" && ! grep -q '"passed": false' "$TMP/starcore-main.json"; then
		ok "starcore 主流程场景通过（开始→升级三选一→选卡→暂停→继续→冲刺）"
	else
		bad "starcore 主流程场景"; tail -25 "$TMP/starcore-main.json"
	fi
	( cd "$ROOT/examples/starcore" && bash "$S/verify.sh" . --query "?speed=4&hp=10&nolevel=1" --steps-file verify-scenario-gameover.txt --out "$TMP/starcore-over-last.png" ) > "$TMP/starcore-over.json" 2>&1 || true
	if grep -q '"ok": true' "$TMP/starcore-over.json" && ! grep -q '"passed": false' "$TMP/starcore-over.json"; then
		ok "starcore 结算流程场景通过（死亡→结算→重开→暂停→返回主菜单）"
	else
		bad "starcore 结算流程场景"; tail -25 "$TMP/starcore-over.json"
	fi
else
	bad "starcore 编译"; tail -10 "$TMP/starcore-build.log"
fi

echo ""
echo "自检结束：通过 $pass 项，失败 $fail 项"
[ "$fail" -eq 0 ]
