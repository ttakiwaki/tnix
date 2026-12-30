{ config, lib, pkgs, ... }:

let
  dir = "${config.home.homeDirectory}/tnix/dotfiles/herdr-app";
  link = name: config.lib.file.mkOutOfStoreSymlink "${dir}/${name}";
  staticFira = pkgs.fira-code.override { useVariableFont = false; };
in
{
  xdg.configFile = {
    # Herdr rendered every requested weight identically with FiraCode-VF.
    "herdr-app/fonts/FiraCode-Regular.ttf".source =
      "${staticFira}/share/fonts/truetype/FiraCode-Regular.ttf";
    "herdr-app/layouts/glass.json".source = link "layouts/glass.json";
    "herdr-app/AGENTS.local.md".source = link "AGENTS.local.md";
    "herdr-app/keys.json" = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      source = link "keys.linux.json";
    };
  };

  # Both apps replace their preferences atomically. Keep writable files and
  # preserve per-machine settings (zoom, sounds, CLI plugins, etc.).
  home.activation.herdrPreferences = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    (
      set -eu
      umask 077
      if [[ -v DRY_RUN ]]; then exit 0; fi
      cd ${lib.escapeShellArg config.xdg.configHome}
      mkdir -p opencode
      mergePrefs() {
        local file="$1" filter="$2"
        if [ -L "$file" ]; then
          echo "Skipping symlinked preferences: $file" >&2
          return
        fi
        tmp=$(mktemp "$file.XXXXXX")
        trap 'rm -f "$tmp"' EXIT
        local source="$file"
        if [ ! -f "$file" ]; then source=/dev/null; fi
        ${pkgs.jq}/bin/jq -es --slurpfile defaults ${../dotfiles/herdr-app/settings.json} \
          "(.[0] // {}) | $filter" "$source" > "$tmp"
        if ! cmp -s "$file" "$tmp"; then
          mv "$tmp" "$file"
        fi
        rm -f "$tmp"
        trap - EXIT
      }
      mergePrefs herdr-app/settings.json \
        '$defaults[0] * . * ($defaults[0] | {font, font_weight, font_ligatures})'
      mergePrefs opencode/cli.json '.theme.name = "kwall"'
    )
  '';
}
