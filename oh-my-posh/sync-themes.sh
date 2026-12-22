#!/usr/bin/env bash
# 从 oh-my-posh 官方仓库同步全部主题到本地 dotfiles。
# 官方文档：https://ohmyposh.dev/docs/themes
# 主题仓库：https://github.com/JanDeDobbeleer/oh-my-posh/tree/main/themes
#
# 用法：
#   ./sync-themes.sh
#
# 行为：
#   1. 通过 GitHub API 取主题文件列表（避免 github.com git clone 被代理拦截）
#   2. 用 raw.githubusercontent.com 并行下载到仓库的 oh-my-posh/themes/
#   3. 在 ~/.config/oh-my-posh/themes/ 建立软链；已存在的名字跳过，
#      避免覆盖你自定义的 atomic / catppuccin 等版本。
set -euo pipefail

# 仓库目录自动探测（脚本所在目录的上一级），兼容 ~/dotfiles 与 ~/zsh-config
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO="JanDeDobbeleer/oh-my-posh"
BRANCH="main"
API="https://api.github.com/repos/${REPO}/contents/themes?ref=${BRANCH}"
RAW_BASE="https://raw.githubusercontent.com/${REPO}/${BRANCH}/themes"
THEME_DIR="$REPO_ROOT/oh-my-posh/themes"
ACTIVE_DIR="$HOME/.config/oh-my-posh/themes"
INDEX="/tmp/omp-themes.json"
PARALLEL=8

mkdir -p "$THEME_DIR" "$ACTIVE_DIR"

echo "→ 获取主题列表：${API}"
curl -fsSL --retry 2 --max-time 60 "$API" -o "${INDEX}.tmp"
mv "${INDEX}.tmp" "$INDEX"

count=$(jq -r 'length' "$INDEX")
echo "→ 共 ${count} 个主题，下载到 ${THEME_DIR}"

jq -r '.[].name' "$INDEX" | xargs -P "$PARALLEL" -I{} \
    sh -c 'curl -fsSL --retry 2 --max-time 60 "$2/$1" -o "$3/$1"' \
    sh {} "$RAW_BASE" "$THEME_DIR"

echo "→ 建立软链到 ${ACTIVE_DIR}（已存在的名字保留不动）"
linked=0
while IFS= read -r -d '' src; do
    name=$(basename "$src")
    dst="${ACTIVE_DIR}/${name}"
    if [[ -e "$dst" || -L "$dst" ]]; then
        continue
    fi
    ln -s "$src" "$dst"
    linked=$((linked + 1))
done < <(find "$THEME_DIR" -maxdepth 1 -type f \( -name '*.omp.json' -o -name '*.omp.yaml' -o -name '*.omp.yml' \) -print0)

total=$(find "$THEME_DIR" -maxdepth 1 -type f \( -name '*.omp.json' -o -name '*.omp.yaml' -o -name '*.omp.yml' \) | wc -l | tr -d ' ')
echo "✓ 完成：本地 ${total} 个主题，新建 ${linked} 条软链"
