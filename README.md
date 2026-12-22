# Zsh 配置管理

macOS + Linux 双平台 zsh 全套配置，一键恢复开发环境。

> **平台差异**：macOS 用 Homebrew 装依赖；Linux 用 apt（**不装 Homebrew**，规避
> portable-ruby 从 ghcr.io 下载失败的问题）。脚本自动按 `uname` 分支，无需手动切换。

## 包含内容

| 组件 | 配置 |
|---|---|
| 终端主题 | oh-my-posh (atomic) |
| 历史搜索 | atuin (Ctrl+R) |
| 模糊搜索 | fzf (Ctrl+T 文件 / Alt+C 目录) |
| 语法高亮 | zsh-syntax-highlighting |
| 自动建议 | zsh-autosuggestions (→ 补全) |
| tldr | tealdeer 中文版 |
| 中文 man | man-pages-zh（`cman ls` 看中文手册，`man` 默认中文） |
| 命令纠错 | thefuck |
| 目录跳转 | z、dirhistory |
| 文件夹备注 | cd 目录自动显示 `.notes` |
| 剪贴板 | copypath、copyfile |
| Homebrew | `Brewfile` 一键安装所有包 |

## 重装系统后恢复

```bash
# macOS
git clone git@github.com:tangjin2580/zsh-config.git ~/dotfiles
bash ~/dotfiles/install.sh

# Linux（Ubuntu/Debian，clone 到任意目录均可，脚本自动探测）
git clone git@github.com:tangjin2580/zsh-config.git ~/zsh-config
bash ~/zsh-config/install.sh
```

> **仓库目录**：`install.sh` 与 `dotfiles` 命令都会自动探测仓库位置
> （`~/dotfiles` 优先，回退 `~/zsh-config`），clone 到别处也能用。
> Linux 无免密 sudo 时脚本会打印待装 apt 命令，手动执行一次后重跑即可。

> 中文 man 手册由 `install-man-zh.sh` 单独负责：
> - macOS：从 codeload 拉取 man-pages-zh 源码编译到 `$(brew --prefix)/share/man/zh_CN`
> - Linux：apt 安装 `manpages-zh` 到 `/usr/share/man/zh_CN`
>
> `install.sh` 最后一步会自动调用；也可单独运行：
> `bash ~/dotfiles/install-man-zh.sh`（FORCE=1 强制重装）。

## 日常维护

只需记一个命令：**`dotfiles`**

```bash
dotfiles push "改了xxx"   # 提交并推送到 GitHub
dotfiles pull             # 从 GitHub 拉取最新配置
dotfiles edit             # 编辑 .zshrc
dotfiles status           # 查看改动
dotfiles log              # 查看提交历史
```

## 文件夹备注

```bash
note "Python 项目"        # 给当前目录写备注
cd ~/project              # 进入目录自动显示：📁 project: Python 项目
note                      # 查看当前目录备注
```
