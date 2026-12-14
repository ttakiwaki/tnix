typeset -U path PATH

path=(
    "$HOME/.local/bin"
    "$HOME/go/bin"
    $path
)
export PATH

# Environment
export EDITOR="nvim"
export VISUAL="nvim"
export WALLPAPER_DIR="$HOME/Downloads/Wallpaper"

# Yazi Open Command
function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  if cwd="$(command cat -- "$tmp")" && [[ -n "$cwd" && "$cwd" != "$PWD" ]]; then
    builtin cd -- "$cwd"
  fi
  rm -f -- "$tmp"
}

ZSH_CONFIG_DIR="${ZSH_CONFIG_DIR:-$HOME/tnix/dotfiles/zsh}"

# OS-Specific Commands
if [[ "$OSTYPE" == "darwin"* ]]; then
    [[ -f "$ZSH_CONFIG_DIR/darwin.zsh" ]] && source "$ZSH_CONFIG_DIR/darwin.zsh"
fi

if [[ "$OSTYPE" == "linux"* ]]; then
  [[ -f "$ZSH_CONFIG_DIR/linux.zsh" ]] && source "$ZSH_CONFIG_DIR/linux.zsh"
fi

if [[ -f ~/.zshrc.local ]]; then
    source ~/.zshrc.local
fi

# Zsh Configurations
PROMPT="%F{5}%n%f@%F{2}%M%f %F{6}%~%f> "
source ~/.nix-profile/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source ~/.nix-profile/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
export PATH="$HOME/bin:$PATH"
