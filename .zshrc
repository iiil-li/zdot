if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

#path stuff
export BUN_INSTALL="$HOME/.bun"
typeset -U path
path=(
  ~/.opencode/bin
  ~/.local/bin
  $BUN_INSTALL/bin
  ~/.npm-global/bin
  $path
  ~/gigacropter/target/release
  /snap/bin
  ~/go/bin
)
export PATH

alias snvim='sudo env "PATH=$PATH" nvim -u $HOME/.config/nvim/init.lua'
alias draft='nvim $HOME/Texts/\!Drafts'
alias x='startx'
export EDITOR=nvim

#set zinit plugin dir

ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

# download if needed

if [ ! -d "$ZINIT_HOME" ]; then
	mkdir -p "$(dirname $ZINIT_HOME)"
	git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

#source/load

source "${ZINIT_HOME}/zinit.zsh"

# Set the window title before a command is executed
preexec() {
  # "ssh " prefix when SSH-ed into a remote host; the command is printed raw
  # so a % in it is not prompt-expanded
  print -Pn "\e]2;${SSH_CONNECTION:+ssh }%n@%M: "
  print -rn -- "${(V)1}"
  print -n "\a"
}

# Reset the window title after the command is done (show current directory)
precmd() {
	# Check if cmus (zmus) is running, skip dynamic titling if true
  if pgrep -x "cmus" > /dev/null; then
    return
  fi
  print -Pn "\e]2;${SSH_CONNECTION:+ssh }%n@%M: %~\a"
}

# Powerlevel10k
zinit ice depth=1; zinit light romkatv/powerlevel10k
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

#add zsh plugins
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions

#load complitions
autoload -U compinit && compinit

# history
HISTSIZE=5000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_find_no_dups

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

alias ls='ls --color'

# fzf: ~/.fzf.zsh (git install) already runs `fzf --zsh`; otherwise use the
# packaged binary directly
if [ -f ~/.fzf.zsh ]; then
  source ~/.fzf.zsh
elif (( $+commands[fzf] )); then
  eval "$(fzf --zsh)"
fi

# Save original Tab widget (once)
typeset -g __TAB_WIDGET
__TAB_WIDGET=$(bindkey '^I' | awk '{print $2}')

# Self-contained on purpose: agent shell snapshots copy chpwd but drop
# underscore-prefixed helpers, so it must not call any.
function chpwd() {
  [[ -o interactive ]] || return 0
  if [[ $PWD == "$HOME/Texts"* ]]; then
    bindkey '^I' expand-or-complete
  else
    bindkey '^I' "$__TAB_WIDGET"
  fi
}

# Apply immediately for current directory
chpwd

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

#key stuff
# Reduce vi mode switch delay (default 40 = 400ms)
KEYTIMEOUT=5

# Vi mode keybindings (zsh auto-enables vi mode via EDITOR=nvim)
# Fix Home/End/Delete in both insert and normal mode
bindkey -M viins '^[[H'  beginning-of-line
bindkey -M viins '^[[F'  end-of-line
bindkey -M viins '^[[3~' delete-char
bindkey -M vicmd '^[[H'  beginning-of-line
bindkey -M vicmd '^[[F'  end-of-line
bindkey -M vicmd '^[[3~' delete-char

# Ctrl shortcuts in insert mode (work like emacs muscle memory)
bindkey -M viins '^a' beginning-of-line
bindkey -M viins '^e' end-of-line
bindkey -M viins '^w' backward-kill-word
bindkey -M viins '^k' kill-line
bindkey -M viins '^[f' forward-word
bindkey -M viins '^[b' backward-word

# Keep interactive agent harnesses detachable on chunkian.
if [[ $HOST == chunkian && -r ~/.config/chunkian/harness-tmux.zsh ]]; then
  source ~/.config/chunkian/harness-tmux.zsh
fi

# Agents write bash; give Claude Code's Bash tool bash, not this zsh.
export CLAUDE_CODE_SHELL=/bin/bash

# Must load last so it wraps every widget defined above.
zinit light zsh-users/zsh-syntax-highlighting


# Added by Antigravity CLI installer
export PATH="/home/zed/.local/bin:$PATH"
