#!/bin/bash
# Zsh Dotfiles 安装脚本（macOS / Linux 通用）
# 用法: bash install.sh
#
# 设计要点：
#   - 仓库目录自动探测为脚本所在目录，不写死 ~/dotfiles
#     （Linux 上仓库可能 clone 成 ~/zsh-config，这里自动兼容）
#   - macOS 走 Homebrew；Linux 走 apt，绕开 ghcr.io 下载 portable-ruby 的坑
#   - 无 sudo 权限时不阻塞，打印待装命令让用户手动执行

set -e

# ── 定位仓库根目录 ──────────────────────────────────────────
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OS="$(uname)"
export DOTFILES

echo "==> 仓库目录: $DOTFILES"
echo "==> 系统: $OS"

# 兼容历史约定：确保 ~/dotfiles 指向仓库（dotfiles() 函数与 README 都用它）
if [ "$DOTFILES" != "$HOME/dotfiles" ] && [ ! -e "$HOME/dotfiles" ]; then
    ln -s "$DOTFILES" "$HOME/dotfiles"
    echo "==> 已建立兼容软链: ~/dotfiles -> $DOTFILES"
fi

# ── 1/6 安装系统依赖 ────────────────────────────────────────
echo ""
echo "==> 1/6 安装系统依赖..."
if [ "$OS" = "Darwin" ]; then
    # ---- macOS: Homebrew ----
    if ! command -v brew &>/dev/null; then
        echo "    未安装 Homebrew，正在安装..."
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi
    brew bundle --file="$DOTFILES/Brewfile"
    brew bundle --file="$DOTFILES/Brewfile.macos"
else
    # ---- Linux: apt（不装 Homebrew，避免 portable-ruby 从 ghcr.io 下载失败）----
    # 只装 shell 体验真正用得上的包；GUI/大块头工具请按需自行安装。
    CORE="zsh fzf lsof curl wget git zsh-autosuggestions zsh-syntax-highlighting"
    # 注意：atuin 不在 Ubuntu 官方源，需单独用官方脚本安装（见下方提示）
    EXTRA="tealdeer zoxide thefuck manpages-zh"
    NEED=""
    for pkg in $CORE $EXTRA; do
        if ! dpkg -l "$pkg" 2>/dev/null | grep -q '^ii'; then
            NEED="$NEED $pkg"
        fi
    done
    NEED=$(echo "$NEED" | xargs)   # 去首尾空格
    if [ -n "$NEED" ]; then
        if sudo -n true 2>/dev/null; then
            echo "    正在 apt 安装:$NEED"
            sudo apt-get update
            # shellcheck disable=SC2086
            sudo apt-get install -y $NEED
        else
            echo "    ⚠️ 无免密 sudo，跳过系统包安装。请先手动执行："
            echo "       sudo apt-get update && sudo apt-get install -y $NEED"
            echo "    （装完重新运行本脚本即可自动跳过已装包）"
        fi
    else
        echo "    Linux 核心依赖已齐全"
    fi
fi

# ── 2/6 安装 oh-my-posh（官方 standalone，跨平台，独立于 brew）──
echo ""
echo "==> 2/6 安装 oh-my-posh（官方 standalone）..."
if ! command -v oh-my-posh &>/dev/null; then
    echo "    未安装 oh-my-posh，正在安装到 ~/.local/bin..."
    mkdir -p "$HOME/.local/bin"
    curl -sS https://ohmyposh.dev/install.sh | bash -s -- -d "$HOME/.local/bin"
else
    echo "    oh-my-posh 已安装: $(oh-my-posh --version)"
fi
# 主题纳入 dotfiles 管理，部署到 standalone 默认读取位置（跨平台）
mkdir -p "$HOME/.config/oh-my-posh/themes"
for t in "$DOTFILES"/oh-my-posh/*.omp.json; do
    [ -f "$t" ] || continue
    ln -sf "$t" "$HOME/.config/oh-my-posh/themes/$(basename "$t")"
done
echo "    主题已就位: $HOME/.config/oh-my-posh/themes/"

# ── 3/6 创建配置软链接 ──────────────────────────────────────
echo ""
echo "==> 3/6 创建配置软链接..."
ln -sf "$DOTFILES/zsh/.zshrc"    "$HOME/.zshrc"
ln -sf "$DOTFILES/zsh/.zprofile" "$HOME/.zprofile"
ln -sf "$DOTFILES/zsh/.zshenv"   "$HOME/.zshenv"
# tealdeer 配置路径按系统区分：
#   macOS → ~/Library/Application Support/tealdeer
#   Linux → $XDG_CONFIG_HOME/tealdeer（默认 ~/.config/tealdeer）
if [ "$OS" = "Darwin" ]; then
    TDLR_DIR="$HOME/Library/Application Support/tealdeer"
else
    TDLR_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/tealdeer"
fi
mkdir -p "$TDLR_DIR"
ln -sf "$DOTFILES/tealdeer/config.toml" "$TDLR_DIR/config.toml"
echo "    tealdeer 配置: $TDLR_DIR/config.toml"

# ── 4/6 启动守护进程 ────────────────────────────────────────
echo ""
echo "==> 4/6 启动守护进程..."
if command -v atuin &>/dev/null; then
    atuin daemon start 2>/dev/null || true
elif [ "$OS" = "Linux" ]; then
    echo "    ℹ️ atuin 不在 apt 源；如需历史同步，可手动安装："
    echo "       curl -sS https://raw.githubusercontent.com/atuinsh/atuin/main/install.sh | bash"
fi

# ── 5/6 下载 tldr 页面缓存（中/英）──────────────────────────
echo ""
echo "==> 5/6 下载 tldr 页面缓存（中/英）..."
if command -v tldr &>/dev/null; then
    tldr --update || echo "    ⚠️ tldr 缓存下载失败，可稍后手动 tldr --update"
else
    echo "    ⚠️ 未找到 tldr，安装系统依赖后可运行 tldr --update"
fi

# ── 6/6 安装中文 man 手册（失败不影响其余配置）─────────────
echo ""
echo "==> 6/6 安装中文 man 手册..."
if bash "$DOTFILES/install-man-zh.sh"; then
    echo "    中文 man 手册安装完成"
else
    echo "    ⚠️ 中文 man 安装失败，可稍后手动运行："
    echo "       bash $DOTFILES/install-man-zh.sh"
fi

echo ""
echo "=============================================="
echo "  安装完成！新开终端或执行 exec zsh -l"
echo "=============================================="
