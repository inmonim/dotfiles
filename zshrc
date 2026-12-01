# Path to your oh-my-zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Preserve tmux-256color inside tmux; default to xterm-256color otherwise
if [ -z "$TMUX" ]; then
  export TERM=xterm-256color
fi
export COLORTERM=truecolor
export LANG="${LANG:-en_US.UTF-8}"

# Set theme to empty because we use Starship prompt
ZSH_THEME=""

# Keep zsh caches & history out of $HOME root (XDG-compliant)
mkdir -p "$HOME/.cache/zsh" "$HOME/.local/state/zsh"
export ZSH_COMPDUMP="$HOME/.cache/zsh/zcompdump-${HOST}-${ZSH_VERSION}"
export HISTFILE="$HOME/.local/state/zsh/history"
export LESSHISTFILE="$HOME/.cache/lesshst"

# Enable plugins
plugins=(
  git
  sudo
  colored-man-pages
  extract
  docker
  docker-compose
  zsh-autosuggestions
  zsh-syntax-highlighting
)

source "$ZSH/oh-my-zsh.sh"

# --- User Environment ---
export PATH="$HOME/.local/bin:/usr/local/bin:$PATH"

if command -v nvim >/dev/null 2>&1; then
  export EDITOR="nvim"
  export VISUAL="nvim"
else
  export EDITOR="vim"
  export VISUAL="vim"
fi

# --- History Settings (shared & deduplicated across SSH/tmux sessions) ---
HISTSIZE=50000
SAVEHIST=50000
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_FIND_NO_DUPS
setopt SHARE_HISTORY
setopt APPEND_HISTORY

# --- Modern CLI Replacements & Aliases ---

# eza (ls replacement)
if command -v eza >/dev/null 2>&1; then
  alias ls="eza --icons --group-directories-first"
  alias ll="eza -lF --icons --git --group-directories-first"
  alias la="eza -alF --icons --git --group-directories-first"
  alias l="eza -l --icons --group-directories-first"
  alias lt="eza --tree --level=2 --icons --group-directories-first"
  alias lta="eza --tree --level=3 --icons -a --ignore-glob='.git|node_modules'"
elif command -v exa >/dev/null 2>&1; then
  alias ls="exa --icons"
  alias ll="exa -lF --icons --git"
  alias la="exa -alF --icons --git"
  alias l="exa -l --icons"
else
  if [ "$(uname)" = "Darwin" ]; then
    alias ls="ls -G"
  else
    alias ls="ls --color=auto"
  fi
  alias ll="ls -lF"
  alias la="ls -alF"
  alias l="ls -CF"
fi

# bat (cat replacement - non-paging for quick terminal reads; use `bat` directly for paging)
if command -v bat >/dev/null 2>&1; then
  alias cat="bat --paging=never"
  alias catp="bat --plain --paging=never"
elif command -v batcat >/dev/null 2>&1; then
  alias cat="batcat --paging=never"
  alias catp="batcat --plain --paging=never"
fi

# fd / ripgrep / disk / system monitors
if command -v duf >/dev/null 2>&1; then
  alias df="duf"
fi
alias dus="du -sh * 2>/dev/null | sort -h"

if command -v btop >/dev/null 2>&1; then
  alias top="btop"
fi

if command -v nvim >/dev/null 2>&1; then
  alias v="nvim"
  alias vi="nvim"
fi

if command -v lazygit >/dev/null 2>&1; then
  alias lg="lazygit"
fi

if command -v fastfetch >/dev/null 2>&1; then
  alias sysinfo="fastfetch"
fi

# --- Server & DevOps Shortcuts ---
alias k="kubectl"
alias ports="sudo ss -tulpn"
alias dps='docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
alias dcu="docker compose up -d"
alias dcd="docker compose down"
alias dcr="docker compose up -d --force-recreate"
alias dcl="docker compose logs -f --tail=100"
alias dcps="docker compose ps"
alias myip='echo "LAN: $(hostname -I | awk "{print \$1}")"; command -v tailscale >/dev/null && echo "Tailscale: $(tailscale ip -4 2>/dev/null || echo N/A)"; echo "Public: $(curl -4 -s -m 3 ifconfig.me || echo N/A)"'

# --- Helper Functions ---

# Create directory and cd into it
mkcd() {
  mkdir -p "$1" && cd "$1"
}

# Quick tmux session attach or create (default session name: main)
t() {
  local session="${1:-main}"
  tmux new-session -A -s "$session"
}

# Fuzzy find a file and open it in $EDITOR
ff() {
  local file
  file=$(fzf --preview 'bat --style=numbers --color=always --line-range :200 {} 2>/dev/null || head -n 200 {}')
  [ -n "$file" ] && "${EDITOR:-vim}" "$file"
}

# Interactive fuzzy process killer
fkill() {
  local pid
  pid=$(ps -ef | sed 1d | fzf -m --header='Select process(es) to kill' | awk '{print $2}')
  if [ -n "$pid" ]; then
    echo "$pid" | xargs kill -"${1:-9}"
  fi
}

# --- Tool Initializations ---

# zoxide (smart cd: use `z <dir>` or `zi` for interactive jump)
if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh)"
fi

# fzf (Ctrl-R history, Ctrl-T files, Alt-C cd)
if command -v fzf >/dev/null 2>&1; then
  if command -v fd >/dev/null 2>&1; then
    export FZF_DEFAULT_COMMAND='fd --type f --strip-cwd-prefix --hidden --follow --exclude .git'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
    export FZF_ALT_C_COMMAND='fd --type d --strip-cwd-prefix --hidden --follow --exclude .git'
  fi

  export FZF_DEFAULT_OPTS='--height 45% --layout=reverse --border --info=inline'
  if command -v bat >/dev/null 2>&1; then
    export FZF_CTRL_T_OPTS="--preview 'bat --style=numbers --color=always --line-range :100 {} 2>/dev/null'"
  fi
  if command -v eza >/dev/null 2>&1; then
    export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --icons --color=always {}'"
  fi

  source <(fzf --zsh) 2>/dev/null || source /usr/share/doc/fzf/examples/key-bindings.zsh 2>/dev/null
fi

# starship prompt
if command -v starship >/dev/null 2>&1; then
  export STARSHIP_CONFIG="$HOME/.config/starship.toml"
  eval "$(starship init zsh)"
fi

# Machine-specific local overrides (not tracked in dotfiles repo)
if [ -f "$HOME/.zshrc.local" ]; then
  source "$HOME/.zshrc.local"
fi
