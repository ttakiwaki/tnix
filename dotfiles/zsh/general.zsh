# Yazi Open Command
function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  if cwd="$(command cat -- "$tmp")" && [[ -n "$cwd" && "$cwd" != "$PWD" ]]; then
    builtin cd -- "$cwd"
  fi
  rm -f -- "$tmp"
}

# Aliases
alias n="nvim"
alias dev="cd ~/dev/"
# Activate the nearest .venv in the current or any parent directory
unalias va 2>/dev/null
va() {
  local dir="$PWD"
  while [[ ! -f "$dir/.venv/bin/activate" ]]; do
    if [[ "$dir" == "/" ]]; then
      echo "va: no .venv found in $PWD or any parent directory" >&2
      return 1
    fi
    dir="${dir:h}"
  done
  source "$dir/.venv/bin/activate"
}
