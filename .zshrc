if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

#path stuff
export PATH="$PATH:/opt/nvim-linux64/bin"
export PATH=$PATH:~/.npm-global/bin
export PATH=$PATH:~/gigacropter/target/release

alias snvim='sudo env "PATH=$PATH" nvim -u $HOME/.config/nvim/init.lua'
alias draft='nvim /home/zed/Texts/\!Drafts'
alias x='startx'
export EDITOR=nvim

#set zinit plugin dir

ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

export PATH=~/.npm-global/bin:$PATH
export PATH=$PATH:/snap/bin
export PATH=$PATH:~/go/bin

# download if needed

if [ ! -d "$ZINIT_HOME" ]; then
	mkdir -p "$(dirname $ZINIT_HOME)"
	git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

export PATH="$PATH:/opt/nvim-linux64/bin"

#source/load

source "${ZINIT_HOME}/zinit.zsh"
# Set the window title before a command is executed
preexec() {
  # Check if you're SSH-ed into a remote host
  if [[ -n "$SSH_CONNECTION" ]]; then
    local remote_user_host="$(whoami)@$HOST"
    print -Pn "\e]2;ssh $remote_user_host: $1\a"
  else
    # Locally, display the command without ssh prefix
    print -Pn "\e]2;$(whoami)@$HOST: $1\a"
  fi
}

# Reset the window title after the command is done (show current directory)
precmd() {
	# Check if cmus (zmus) is running, skip dynamic titling if true
  if pgrep -x "cmus" > /dev/null; then
    return
  fi
  # If you're in an SSH session, prepend SSH info and show current directory
  if [[ -n "$SSH_CONNECTION" ]]; then
    local remote_user_host="$(whoami)@$HOST"
    print -Pn "\e]2;ssh $remote_user_host: %~\a"
  else
    # Locally, display user@hostname and current directory
    print -Pn "\e]2;$(whoami)@$HOST: %~\a"
  fi
}
#add powerlevel10k, if requested

# Powerlevel10k configuration
if [ -d "$ZINIT_HOME" ]; then
    if [ -f ~/.p10k.zsh ]; then
        source ~/.p10k.zsh
    fi
    zinit ice depth=1; zinit light romkatv/powerlevel10k
fi


#add zsh plugins
zinit light zsh-users/zsh-syntax-highlighting
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions

#load complitions
autoload -U compinit && compinit

# history
HISTSIZE=5000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
HISTDUP=erase
setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_find_no_dups

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

alias ls='ls --color'

[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

eval "$(fzf --zsh)"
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

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"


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
export PATH="$HOME/.local/bin:$PATH"

# Powerlevel10k configuration
if [ -d "$ZINIT_HOME" ]; then
    source "$ZINIT_HOME/zinit.zsh"
    zinit ice depth=1; zinit light romkatv/powerlevel10k
    [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
fi

# Keep interactive agent harnesses detachable on chunkian.
[[ $HOST != chunkian ]] || source ~/.config/chunkian/harness-tmux.zsh

# Agents write bash; give Claude Code's Bash tool bash, not this zsh.
export CLAUDE_CODE_SHELL=/bin/bash

# opencode
export PATH=/home/zed/.opencode/bin:$PATH
