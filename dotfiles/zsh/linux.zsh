# Nix Aliases
alias ngc="nix-collect-garbage -d"
alias nrs="home-manager switch --flake ~/tnix#arch --impure --option warn-dirty false"
alias nfu="nix flake update --flake ~/tnix"

# History
HISTFILE="$HOME/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY HIST_IGNORE_DUPS
