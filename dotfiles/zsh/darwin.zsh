function start-hyprland() {
  pgrep -x borders >/dev/null || nohup borders >/dev/null 2>&1 &
  pgrep -x sketchybar >/dev/null || nohup sketchybar >/dev/null 2>&1 &
}

function kill-hyprland() {
  pkill -x borders
  pkill -x sketchybar
}

alias poweroff="osascript -e 'tell app \"System Events\" to shut down'"

# Nix & Brew Aliases
alias ngc="nix-collect-garbage -d"
alias nrs="home-manager switch --flake ~/tnix#macos --impure --option warn-dirty false"
alias nfu="nix flake update --flake ~/tnix"
alias brs='brew bundle install --file="$HOME/tnix/hosts/macos/Brewfile" && brew bundle cleanup --file="$HOME/tnix/hosts/macos/Brewfile" --force --zap'
