# ==============================
# 非交互模式跳过
# ==============================
if [[ $- != *i* ]]; then
    return
fi

# ==============================
# PATH 配置
# ==============================
# Homebrew 与 ~/.local/bin 已由 ~/.zprofile 统一设置，此处不再重复 export。
# 去重由 ~/.zshenv 的 `typeset -U path PATH` 保证。

# ==============================
# fzf 模糊搜索（Ctrl+T 搜文件、Alt+C 跳目录）
# ==============================
if command -v fzf >/dev/null 2>&1; then
    # fzf >= 0.48 支持 `fzf --zsh`；旧版（如 Ubuntu apt 的 0.44）回退到包内 key-bindings
    if fzf --zsh >/dev/null 2>&1; then
        source <(fzf --zsh)
    else
        for _fzf_kb in /usr/share/doc/fzf/examples/key-bindings.zsh \
                       /usr/share/fzf/key-bindings.zsh \
                       "${HOMEBREW_PREFIX:-}/share/fzf/key-bindings.zsh"; do
            if [ -f "$_fzf_kb" ]; then
                source "$_fzf_kb"
                break
            fi
        done
        unset _fzf_kb
    fi
fi

# ==============================
# oh-my-zsh 配置
# ==============================
export ZSH="$HOME/.oh-my-zsh"

plugins=(
    git
    extract                 # 解压各种压缩文件
    colored-man-pages       # 彩色 man 文档
    command-not-found       # 未找到命令提示安装
    dirhistory              # Alt+←→ 导航目录历史
    web-search              # 命令行快速搜索
    sudo                    # 按两次 ESC 自动加 sudo
    docker                  # Docker 别名
    docker-compose          # Docker Compose 别名
)
# macOS 专属插件（Linux 上不存在 pbcopy/pbpaste 等，加载会报错）
if [[ "$(uname)" == "Darwin" ]]; then
    plugins+=(
        brew                # Homebrew 补全与别名
        macos               # macOS 专用命令（pfd/pbcopy 等）
        copypath            # 复制当前路径到剪贴板
        copyfile            # 复制文件内容到剪贴板
    )
fi

# ==============================
# Ghostty zsh 补全自动同步（仅 macOS）
# Ghostty.app 内的补全文件属主是 macports，oh-my-zsh 的 compaudit 会拒绝加载；
# 每次开 shell 检查内容，把「用户拥有的副本」放到 Homebrew site-functions。
# 升级 Ghostty 后无需手动复制，新开终端即自动生效。
# ==============================
if [[ "$(uname)" == "Darwin" ]]; then
    _ghostty_comp_src="/Applications/Ghostty.app/Contents/Resources/zsh/site-functions/_ghostty"
    _ghostty_comp_dst="${HOMEBREW_PREFIX:-/opt/homebrew}/share/zsh/site-functions/_ghostty"
    _ghostty_comp_ok=0
    if [[ -f "$_ghostty_comp_src" ]]; then
        if [[ -f "$_ghostty_comp_dst" && ! -L "$_ghostty_comp_dst" ]] \
            && cmp -s "$_ghostty_comp_src" "$_ghostty_comp_dst"; then
            _ghostty_comp_ok=1
        fi
        if (( ! _ghostty_comp_ok )); then
            # 先删掉可能存在的旧符号链接，避免 install 跟随链接覆盖 App 内文件
            rm -f "$_ghostty_comp_dst"
            install -m 644 "$_ghostty_comp_src" "$_ghostty_comp_dst" 2>/dev/null
        fi
    fi
    unset _ghostty_comp_src _ghostty_comp_dst _ghostty_comp_ok
fi

if [ -f "$ZSH/oh-my-zsh.sh" ]; then
    source "$ZSH/oh-my-zsh.sh"
else
    # Linux 上可能未装 oh-my-zsh；跳过而非报错。装法见 README。
    echo "⚠️ 未找到 oh-my-zsh ($ZSH)，部分插件不可用；可运行 sh -c \"\$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)\"" >&2
fi

# ==============================
# 基本设置
# ==============================
export LANG=en_US.UTF-8
# ls 颜色：macOS 用 BSD 的 LSCOLORS，Linux 用 GNU 的 LS_COLORS
if [[ "$(uname)" == "Darwin" ]]; then
    export CLICOLOR=1
    export LSCOLORS=ExGxFxdaCxDaDahbadeche
else
    export LS_COLORS='di=34:ln=36:so=35:pi=33:ex=32:bd=34;46:cd=34;43:su=30;41:sg=30;43:tw=30;42:ow=30;43'
fi

# ==============================
# oh-my-posh 主题（standalone 安装：二进制在 ~/.local/bin，主题在 ~/.config/oh-my-posh）
# 不再依赖 brew --prefix（brew 版已卸载，避免版本混乱）
# ==============================
if command -v oh-my-posh >/dev/null 2>&1; then
    OMP_CONFIG="${OH_MY_POSH_CONFIG:-$HOME/.config/oh-my-posh/themes/if_tea.omp.json}"
    if [[ -f "$OMP_CONFIG" ]]; then
        eval "$(oh-my-posh init zsh --config "$OMP_CONFIG")"
    fi
fi

# ==============================
# 插件：语法高亮 & 自动建议（须在 atuin 之前加载）
# macOS: $HOMEBREW_PREFIX/share；Linux apt: /usr/share/zsh/...
# ==============================
for _sh_dir in "${HOMEBREW_PREFIX:-/nonexistent}/share" "/usr/share/zsh"; do
    if [ -s "$_sh_dir/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]; then
        source "$_sh_dir/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
        break
    fi
done
for _as_dir in "${HOMEBREW_PREFIX:-/nonexistent}/share" "/usr/share/zsh"; do
    if [ -s "$_as_dir/zsh-autosuggestions/zsh-autosuggestions.zsh" ]; then
        source "$_as_dir/zsh-autosuggestions/zsh-autosuggestions.zsh"
        break
    fi
done
unset _sh_dir _as_dir

# ==============================
# Atuin 历史命令（仅 Ctrl+R 触发，不占用 ↑↓）
# ==============================
if command -v atuin >/dev/null 2>&1; then
    eval "$(atuin init zsh --disable-up-arrow)"
fi

# ==============================
# History 配置
# ==============================
HISTSIZE=10000
SAVEHIST=10000
HISTFILE="$HOME/.zsh_history"
setopt HIST_IGNORE_ALL_DUPS   # 忽略重复命令
setopt HIST_IGNORE_SPACE      # 忽略空格开头的命令
setopt HIST_REDUCE_BLANKS     # 去除多余空格
setopt SHARE_HISTORY          # 跨终端共享历史

# ==============================
# 常用别名
# ==============================
alias ll='ls -alhF'
alias la='ls -Ah'
alias l='ls -CF'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias grep='grep --color=auto'
alias ip='curl -s https://ifconfig.me && echo'

# ==============================
# dotfiles 管理命令
# ==============================
dotfiles() {
    # 仓库目录自动探测：~/dotfiles（macOS 约定）或 ~/zsh-config（Linux 常见）
    local repo="$HOME/dotfiles"
    [[ -d "$repo/.git" ]] || repo="$HOME/zsh-config"
    case "${1:-}" in
        push)   cd "$repo" && git add -A && git commit -m "${2:-update}" && git push ;;
        pull)   cd "$repo" && git pull ;;
        edit)   ${EDITOR:-vim} "$repo/zsh/.zshrc" ;;
        status) cd "$repo" && git status ;;
        log)    cd "$repo" && git log --oneline -10 ;;
        *)      echo "用法: dotfiles {push|pull|edit|status|log} [commit信息]  (仓库: $repo)" ;;
    esac
}
# ==============================
# 文件夹备注（cd 进入目录时自动显示 .notes 文件内容）
# ==============================
autoload -Uz add-zsh-hook
chpwd_show_note() {
    if [[ -f .notes ]]; then
        printf '\033[33m📁 %s:\033[0m \033[36m%s\033[0m\n' "$(basename "$PWD")" "$(head -1 .notes)"
    fi
}
add-zsh-hook chpwd chpwd_show_note

note() {
    if [[ -z "$1" ]]; then
        cat .notes 2>/dev/null || echo "用法: note '你的备注'"
    else
        echo "$1" > .notes && echo "✓ 备注已保存: $1"
    fi
}

# ==============================
# tldr 中文别名（tealdeer）
# ==============================
alias tldr='tldr --language zh'
alias tldr-update='tldr --update'

# ==============================
# 端口查询工具
# ==============================
# 查看指定端口的监听进程（用法：listen 5128）
listen() {
    lsof -nP -iTCP:"$1" -sTCP:LISTEN
}
# 列出本机所有监听端口（用法：openports）
openports() {
    lsof -nP -iTCP -sTCP:LISTEN
}
# 杀掉监听指定端口的进程（用法：killport 5128；强制：killport -9 5128）
killport() {
    local sig="" port="$1"
    [[ "$1" == "-9" || "$1" == "-KILL" ]] && { sig="-9"; port="$2"; }
    local pid
    pid=$(lsof -tiTCP:"$port" -sTCP:LISTEN -nP)
    if [[ -n "$pid" ]]; then
        echo "→ 终止监听端口 $port 的进程 PID: $pid"
        kill $sig $pid
    else
        echo "✗ 没有进程监听端口 $port"
    fi
}

# ==============================
# zoxide：基于 frecency 的目录跳转（替代原先不可靠的 x-cmd c）
# 每次 cd / 任意方式切目录都会被自动记录，c 关键词即可模糊跳回
# ==============================
if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init zsh)"
fi

# ==============================
# x-cmd 工具（保留 x 命令本身，c 已改映射 zoxide）
# ==============================
if [[ -f "$HOME/.x-cmd.root/X" ]]; then
    . "$HOME/.x-cmd.root/X" &>/dev/null
    alias x="___x_cmd"
    # c 原映射 x cd，现改为 zoxide（模糊跳转更可靠，且自动学习普通 cd）
    alias c='z'
fi

# ==============================
# thefuck 命令纠错
# ==============================
# Ubuntu 24.04 的 thefuck 3.29 依赖已移除的 py3.12 `imp` 模块，加载会崩；
# 先探测能否正常输出 alias，失败则跳过并提示，避免污染每次开终端。
if command -v thefuck >/dev/null 2>&1; then
    _tf_alias="$(thefuck --alias 2>/dev/null)"
    if [[ -n "$_tf_alias" ]]; then
        eval "$_tf_alias"
        eval "$(thefuck --alias FUCK 2>/dev/null)"
    else
        echo "⚠️ thefuck 加载失败（Python 3.12 缺 imp 模块），已跳过；可 pip install thefuck 覆盖系统版" >&2
    fi
    unset _tf_alias
fi

# ==============================
# Docker CLI 补全
# ==============================
fpath=("$HOME/.docker/completions" $fpath)
autoload -Uz compinit && compinit -u

# ==============================
# JetBrains IDE JVM 参数
# ==============================
[ -s "$HOME/.jetbrains.vmoptions.sh" ] && . "$HOME/.jetbrains.vmoptions.sh"

# ==============================
# 其他 PATH
# ==============================
# ~/.dotnet 已在 ~/.zprofile 设置。
# ~/.mavis/bin 原先被 MiniMax 工具重复写入两次，这里合并为一次。
path=("$HOME/.mavis/bin" $path)

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# ==============================
# 中文 man 手册（man-pages-zh）
# 用法：cman <命令>   例：cman ls
# 跨平台：按系统探测中文 man 路径——
#   macOS：Homebrew 装的 man-pages-zh，在 $HOMEBREW_PREFIX/share/man/zh_CN
#   Linux：apt 的 manpages-zh，在 /usr/share/man/zh_CN
# 仅调用时把 LANG 切到 zh_CN.UTF-8，不影响全局会话；
# MANPATH 末尾的冒号表示追加系统默认 man 路径，作为英文回退。
# 想让 `man` 默认显示中文，可保持下方 alias man='cman'。
# ==============================
cman() {
    local mp="" zh_locale="zh_CN.UTF-8"
    # 中文 man 目录（存在才加入，避免无效路径）
    [ -d "${HOMEBREW_PREFIX:-}/share/man/zh_CN" ] && mp="${HOMEBREW_PREFIX}/share/man/zh_CN"
    [ -d /usr/share/man/zh_CN ] && mp="${mp:+$mp:}/usr/share/man/zh_CN"
    # Homebrew 命令（git/node 等）的英文 man 页，存在也一并加入
    [ -d "${HOMEBREW_PREFIX:-}/share/man" ] && mp="${mp:+$mp:}${HOMEBREW_PREFIX}/share/man"
    # Linux 常未生成 zh_CN.UTF-8 locale，回退到 C.UTF-8 避免告警
    if ! locale -a 2>/dev/null | grep -qi '^zh_CN\.utf8$'; then
        zh_locale="C.UTF-8"
    fi
    LANG="$zh_locale" LC_ALL="$zh_locale" \
    MANPATH="${mp:+$mp:}" \
    command man "$@"
}

# 让 `man` 默认显示中文（有中文页用中文，没有则回退英文）
alias man='cman'
