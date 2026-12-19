#!/usr/bin/env bash
# 安装 hxmaker 技能到 Claude Code 的用户级技能目录
# 用法: ./install.sh [--target 目录] [--copy] [--force]
#   默认目标: ~/.claude/skills ，默认以符号链接方式安装（仓库更新后立即生效）
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${HOME}/.claude/skills"
MODE="link"
FORCE=0

while [ $# -gt 0 ]; do
	case "$1" in
		--target) TARGET="$2"; shift 2 ;;
		--copy) MODE="copy"; shift ;;
		--force) FORCE=1; shift ;;
		--help|-h)
			echo "用法: $(basename "$0") [--target 目录] [--copy] [--force]"
			echo "  默认安装到 ~/.claude/skills（符号链接）；--copy 复制文件；--force 覆盖已存在的同名技能"
			exit 0
			;;
		*) echo "未知参数: $1" >&2; exit 1 ;;
	esac
done

mkdir -p "$TARGET"
for skill in "$SRC"/skills/*/; do
	name="$(basename "$skill")"
	dest="$TARGET/$name"
	if [ -e "$dest" ] || [ -L "$dest" ]; then
		if [ "$FORCE" -eq 1 ]; then
			rm -rf "$dest"
		else
			echo "已存在，跳过: ${dest}（加 --force 覆盖）"
			continue
		fi
	fi
	if [ "$MODE" = "copy" ]; then
		cp -R "${skill%/}" "$dest"
		echo "已复制安装: $name -> $dest"
	else
		ln -s "${skill%/}" "$dest"
		echo "已链接安装: $name -> $dest"
	fi
done

# 给脚本加上可执行权限（复制模式下可能丢失）
chmod +x "$TARGET"/*/scripts/*.sh "$TARGET"/*/scripts/*.mjs 2>/dev/null || true
echo ""
echo "安装完成。在 Claude Code 中直接用自然语言描述 hxmaker 游戏任务即可触发；"
echo "也可以输入 /hxmaker-game 手动调用。"
