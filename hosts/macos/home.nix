{ config, ... }:

let
  dotfilesDir = "${config.home.homeDirectory}/tnix/dotfiles";
  currentDir = "${config.home.homeDirectory}/tnix/hosts/macos";
in
{
  imports = [
    ../../modules/macpkgs.nix
    ../../modules/corepkgs.nix
    ../../modules/extrapkgs.nix
  ];

  home.username = builtins.getEnv "USER";
  home.homeDirectory = builtins.getEnv "HOME";
  home.stateVersion = "24.11";
  home.enableNixpkgsReleaseCheck = false;

  news.display = "silent";

  xdg.configFile = {
    # Configuration Directories
    "kitty".source = config.lib.file.mkOutOfStoreSymlink "${currentDir}/dotfiles/kitty";
    "btop".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/btop";
    "fastfetch".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/fastfetch";
    "sketchybar".source = config.lib.file.mkOutOfStoreSymlink "${currentDir}/dotfiles/sketchybar";
    "borders".source = config.lib.file.mkOutOfStoreSymlink "${currentDir}/dotfiles/borders";
    "yazi".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/yazi";
    "nvim".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/nvim";
    "zed".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/zed";
    "zsh".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/zsh";
    "kwall".source = config.lib.file.mkOutOfStoreSymlink "${currentDir}/dotfiles/kwall";
  };
  home.file = {
    # Individual Files
    ".zshrc".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/.zshrc";

    # Agent Skills
    ".agents".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/.agents";
  };

  programs.home-manager.enable = true;
}
