#!/bin/zsh
# To profile uncomment below and the last line of the config
# zmodload zsh/zprof

# Detect if in chroot (good for prompt and cros development). Not by root's
# inode: it is 2 on ext4 and APFS but 256 on btrfs. As a user it can't read
# /proc/1/root and says "Permission denied"; that exits 1 (not a chroot) too.
if command -v systemd-detect-virt >/dev/null && systemd-detect-virt --quiet --chroot 2>/dev/null; then
    export HOST="$HOST-chroot"
fi

export PATH="$PATH:$HOME/.local/scripts:$HOME/bin:$HOME/.local/bin"
# Rust: cargo install and binstall put binaries in ~/.cargo/bin. Not through
# ~/.cargo/env: only rustup's own installer writes it, Arch's rustup doesn't.
[[ ":$PATH:" == *":${CARGO_HOME:-$HOME/.cargo}/bin:"* ]] || export PATH="${CARGO_HOME:-$HOME/.cargo}/bin:$PATH"

# Homebrew: the Mac, or Linuxbrew on Debian and Fedora (where deps installs
# everything through it). Same candidates as ensure_brew in scripts/lib/os.sh.
for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    if [[ -x $_brew ]]; then
        eval "$($_brew shellenv)"
        break
    fi
done
unset _brew
export MANPATH="$HOME/man/":$MANPATH

export EDITOR="nvim" # opens in terminal
export ALTERNATE_EDITOR="vi"

# Only where the SDK was unpacked there by hand: set, it stops the omz gcloud
# plugin from finding a packaged one (/opt/google-cloud-cli on Arch), and
# gcloud loses its completion.
[[ -d $HOME/bin/google-cloud-sdk ]] && export CLOUDSDK_HOME=$HOME/bin/google-cloud-sdk

# Settings read by the oh-my-zsh lib (loaded by antidote below).
COMPLETION_WAITING_DOTS="true"
HIST_STAMPS="mm/dd/yyyy"

# Plugins are listed in ~/.zsh_plugins.txt and loaded by antidote below.
# These tell its conditional: annotations whether to load a plugin.
function is-macos() { [[ "$OSTYPE" == darwin* ]] }
function is-not-vim() { [[ -z "$VIM" ]] }

if is-not-vim; then
  # Vi Mode Setup
  VI_MODE_RESET_PROMPT_ON_MODE_CHANGE=true
  VI_MODE_SET_CURSOR=true
  MODE_INDICATOR='%B%F{red}<<<NORMAL MODE%b%f'

  # Key bindings (like normal to insert mode in vi mode)
  bindkey -M viins 'jk' vi-cmd-mode
fi

# fzf setup
export FZF_DEFAULT_OPTS='--bind ctrl-f:page-down,ctrl-b:page-up'

# zoxide setup
export ZOXIDE_CMD_OVERRIDE="cd"

# antidote clones itself and the plugins on first start. It keeps them in
# ~/.cache/antidote (~/Library/Caches/antidote on the Mac).
ANTIDOTE_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/antidote
if [[ ! -d $ANTIDOTE_DIR ]]; then
    git clone --depth=1 https://github.com/mattmc3/antidote.git "$ANTIDOTE_DIR"
fi
# My own completions (hyprctl); before antidote load, which runs compinit.
fpath=(~/.config/zsh/completions $fpath)
zstyle ':antidote:bundle' use-friendly-names 'yes'
source $ANTIDOTE_DIR/antidote.zsh
antidote load

# Keybinds

# vi-mode resets keymaps, so restore tab after all plugins have loaded. Tab
# goes to fzf's completion (the omz fzf plugin loads it), which handles the
# `**<Tab>` trigger itself and hands every other tab to fzf-tab.
fzf_default_completion=fzf-tab-complete
bindkey -M emacs '^I' fzf-completion
bindkey -M viins '^I' fzf-completion
bindkey '^R' fzf-history-widget

# History search
bindkey '^p' history-substring-search-up
bindkey '^n' history-substring-search-down
bindkey -M vicmd 'k' history-substring-search-up
bindkey -M vicmd 'j' history-substring-search-down

#################### User configuration ###############################
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.zsh/cache
zstyle ':fzf-tab:*' fzf-command ftb-tmux-popup

# The prompt is starship; see the bottom of this file and ~/.config/starship.toml.

alias pls='sudo $(fc -ln -1)'
alias fuck=pls
alias :q="exit"

# ls aliases
alias ls="eza --group-directories-first --git"
alias ll="eza -l --group-directories-first --git"
alias la="eza -la --group-directories-first --git"
alias tree="eza -T --group-directories-first --git"

# Inside tmux, the outer terminal's TERM (so chafa picks the right image protocol).
if [[ -n $TMUX ]]; then
    export UNDERLYING_TERM=$(tmux display-message -p "#{client_termname}")
fi
alias cati='TERM=${UNDERLYING_TERM:-$TERM} chafa'

# Used for neovim workspaces.
export PROJECT_DIRS="$HOME/src"

# node/js/deno stuff
export DENO_INSTALL="$HOME/.deno"
export PATH="$DENO_INSTALL/bin:$PATH"

if [[ -f /etc/debian_version ]]; then
    # Apt
    alias sau="sudo apt update"
    alias saup="sudo apt upgrade"
    alias sai="sudo apt install"
    alias sar="sudo apt remove"
  alias as="apt search"
    alias asho="apt show"
elif [ -x "$(command -v pamac)" ]; then
  function display_pkg_build() {
    pamac clone $1
    bat /var/tmp/pamac-build-$USER/$1/PKGBUILD
  }
  function pP() {
    display_pkg_build
  }

  alias p="pamac"
  alias pi="pamac install"
  alias pb="pamac build"
  alias pI="pamac info"
  alias pr="pamac remove"
  alias pu="pamac update"
fi

# Application default arguments
alias mdless="mdless -I"
export LESS="-R -I"

# qmd search over the Obsidian vault in ~/Obsidian, which `mise run qmd` indexes
# (and keeps indexed) as the named index "brain": qmd-brain query "...".
alias qmd-brain="qmd --index brain"

# Override some common aliases
alias -g G='| rg'
alias -g L='| bat'
alias -g LL='2>&1 | bat'

# Override date to print many dates
function dates() {
    echo "UTC: $(TZ=UTC date)\n"
    echo "JST: $(TZ=Asia/Tokyo date)\n"
    echo "PST: $(TZ=America/Los_Angeles date)\n"
    echo "EST: $(TZ=America/New_York date)"
}

# qlinit <dir>: a Common Lisp project skeleton (quickproject, through Quicklisp)
# in <dir>, created if it isn't there, named after its last component; then cd
# into it. It asks for a description, version, license (fzf) and dependencies
# (alexandria, fset, arrows and neat-lambda unless you say otherwise):
# Quicklisp systems, or owner/repo for one on GitHub. A blank answer takes the
# default.
# ~/.config/quickproject/qlinit.lisp makes the project from the template next
# to it, with a qlfile for qlot, which puts the libraries in the project's
# .qlot/ (qlot is a quickproject alternative only for the libraries: it makes
# no skeleton). In an existing directory it replaces the template's files and
# leaves the rest alone. The author is git's user.name <user.email>. Then it
# pins SBCL and icl in the project's mise.toml, whose tasks build, run, test
# and start a REPL, and installs the libraries (mise run deps).
function qlinit() {
  if (( $# != 1 )); then
    echo "usage: qlinit <dir>" >&2
    return 1
  fi
  local dir=${1:A}
  local name=$(git config user.name) email=$(git config user.email) author=
  [[ -n $name ]] && author="$name${email:+ <$email>}"

  local description version license depends
  read -r "description?Description (blank for none): " || return
  read -r "version?Version [0.0.1]: " || return
  # Enter takes the highlighted license, or what was typed when nothing
  # matches it; Esc takes MIT.
  license=$(print -l MIT Apache-2.0 BSD-3-Clause BSD-2-Clause ISC 0BSD \
      LLGPL LGPL-3.0-or-later LGPL-2.1-or-later GPL-3.0-or-later \
      GPL-2.0-or-later AGPL-3.0-or-later MPL-2.0 EPL-2.0 BSL-1.0 Zlib \
      Unlicense CC0-1.0 Proprietary \
    | fzf --height=~20 --reverse --prompt='License> ' \
          --header='Enter picks (or keeps what you typed), Esc for MIT' \
          --bind='enter:accept-or-print-query')
  echo "License: ${license:-MIT}"
  read -r "depends?Depends on [alexandria fset arrows HenryS1/neat-lambda] (space-separated systems or GitHub owner/repo, - for none): " \
    || return
  case $depends in
    '') depends="alexandria fset arrows HenryS1/neat-lambda" ;;
    -) depends= ;;
  esac

  mkdir -p -- "$dir" || return
  QLINIT_DIR=$dir QLINIT_NAME=${dir:t} QLINIT_AUTHOR=$author \
  QLINIT_DESCRIPTION=$description QLINIT_VERSION=$version \
  QLINIT_LICENSE=$license QLINIT_DEPENDS=$depends \
    sbcl --noinform --non-interactive --load ~/.config/quickproject/qlinit.lisp \
    || return
  cd -- "$dir" || return
  # The project's SBCL and icl, pinned to the latest, for its tasks; then its
  # libraries, with that SBCL.
  mise trust --quiet && mise use --pin conda:sbcl github:atgreen/icl \
    && mise run deps
}

# vcs (jj and git) aliases
# Print a pretty git log up to each local branches tracking branch
# $1 is the upstream branch youd like to build from
alias grbi='git rebase -i --update-refs --autosquash'
alias j=jj
# jujutsu completions
source <(COMPLETE=zsh jj)

# Completions for tools with no zsh plugin that can print their own. Many come
# from a project's mise.toml, so instead of generating them at startup, each
# gets a stub that asks the tool for its script on the first tab.
typeset -gA _lazy_completions
function lazy_completion() { # <command> <command line that prints its zsh completion script>
  _lazy_completions[$1]=$2
  compdef _lazy_completion $1
}
function _lazy_completion() {
  local generator=${_lazy_completions[$service]}
  local program=${generator%% *}
  (( $+commands[$program] )) || return 1
  # The script registers its own completion function with compdef.
  source <(${(z)generator} 2>/dev/null)
  local fn=$_comps[$program]
  [[ -n $fn && $fn != _lazy_completion ]] || return 1
  compdef $fn $service
  $fn "$@"
}
lazy_completion flyctl "flyctl completion zsh"
lazy_completion fly "flyctl completion zsh"
lazy_completion esc "esc completion zsh"
lazy_completion pnpm "pnpm completion zsh"
lazy_completion codex "codex completion zsh"
# These ship no zsh completion, so zsh reads their options from --help. Only
# list a command whose --help just prints and exits: some GUI programs (godot)
# start up instead, which is why this isn't the fallback for every command.
compdef _gnu_generic fzf sbcl clj clojure jank tokei ncdu viu presenterm \
  rsvg-convert pw-play notify-send lspci bino protontricks git-quick-stats
# Arch's azure-cli ships only a bash completion, where the omz azure plugin
# doesn't look.
if [[ -r /usr/share/bash-completion/completions/az ]] && (( $+commands[az] )); then
  autoload -U +X bashcompinit && bashcompinit
  source /usr/share/bash-completion/completions/az
fi
# tdl, tds, tdlm and tsl: Omarchy's tmux dev layouts, with completion.
[[ -f ~/.config/zsh/tmux-layouts.zsh ]] && source ~/.config/zsh/tmux-layouts.zsh
# JJ Workspace switcher
function jjws() {
  local selection
  selection=$(jj workspace list -T 'self.name() ++ "\t" ++self.root() ++ "\n"' \
    | fzf --prompt="workspace> " \
          --delimiter='\t' \
          --with-nth=1 \
          --preview 'jj log -T "builtin_log_comfortable" -R {2}') \
    || return

  local dir
  dir=$(echo "$selection" | cut -f2)
  cd "$dir"
}

# Golang stuff
# Go bin path
export PATH=$HOME/go/bin:$PATH
# export GOFUMPT_SPLIT_LONG_LINES="on"

# Nix
if [ -e /home/brpol/.nix-profile/etc/profile.d/nix.sh ]; then . /home/brpol/.nix-profile/etc/profile.d/nix.sh; fi # added by Nix installer

# tabtab source for packages
# uninstall by removing these lines
[[ -f ~/.config/tabtab/zsh/__tabtab.zsh ]] && . ~/.config/tabtab/zsh/__tabtab.zsh || true

# asdf setup if it exists
[[ -f ~/.asdf/asdf.sh ]] && . ~/.asdf/asdf.sh || true

# press f to pay respects
eval "$(pay-respects zsh --alias)"

# mise setup
eval "$(mise activate zsh)"

# Elixir/erlang stuff
# alias mixnew="mix gen bpollack_elixir_template"
export ERL_AFLAGS="-kernel shell_history enabled" # enable shell history
export PATH="$HOME/.mix/escripts:$PATH"
# Two directories up from elixir executable
export ELIXIR_SRC_DIR=$(which elixir | xargs dirname | xargs dirname)

# source vulkan sdk if present
if [[ -f $HOME/bin/vulkan/setup-env.sh ]]; then
    echo "Sourcing vulkan sdk"
    source $HOME/bin/vulkan/setup-env.sh
fi

# source any machine specific stuff
if [[ -f $HOME/.zshrc.local ]]; then
    echo "Sourcing zshrc local only file..."
    source $HOME/.zshrc.local
fi
# If This is a mac, source any machine specific stuff
if [[ "$OSTYPE" == "darwin"* ]]; then
    echo "Sourcing mac zshrc file..."
    source $HOME/.zshrc.mac
fi

# AI stuff
#
# Claude Code persists the selected model and machine-specific settings here.
# Load the tracked shared layer separately so those writes stay local.
alias claude='command claude --settings "$HOME/.claude/settings.shared.json"'

# show a welcome message and fortune!
if [ -x "$(command -v lolcat)" ]; then
    echo "Welcome to $HOST!" | lolcat
else
    echo "Welcome to $HOST!"
fi

# Hacker News MOTD
_hn_output=$(source "$HOME/.local/bin/hacker-news.sh")
if [[ -n "$_hn_output" ]]; then
    echo "$_hn_output"
else
    echo "⏳ Fetching Hacker News in the background..."
fi
unset _hn_output

# new prompt starship

eval "$(starship init zsh)"

# Hook to pass the current history event number to Starship
update_starship_histcmd() {
  export STARSHIP_HISTCMD="$HISTCMD"
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd update_starship_histcmd
