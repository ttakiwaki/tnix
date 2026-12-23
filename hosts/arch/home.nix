{ config, ... }:

let
  dotfilesDir = "${config.home.homeDirectory}/tnix/dotfiles";
in
{
  imports = [
    ../../modules/corepkgs.nix
    ../../modules/extrapkgs.nix
    ../../modules/linuxpkgs.nix
  ];

  home.username = builtins.getEnv "USER";
  home.homeDirectory = builtins.getEnv "HOME";
  home.stateVersion = "24.11";
  home.enableNixpkgsReleaseCheck = false;

  news.display = "silent";

  fonts.fontconfig.enable = true;

  xdg.configFile = {
    # Configuration Directories
    "kitty".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/linux_specific/kitty";
    "btop".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/btop";
    "fastfetch".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/fastfetch";
    "hypr".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/linux_specific/hypr";
    "quickshell".source =
      config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/linux_specific/quickshell";
    "yazi".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/yazi";
    "nvim".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/nvim";
    "rofi".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/linux_specific/rofi";
    "cava".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/linux_specific/cava";
    "zsh".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/zsh";
    "kwall".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/kwall";
  };
  home.file = {
    # Individual Files
    ".zshrc".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/.zshrc";

    # Agent Skills
    ".agents".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/.agents";
  };

  programs.home-manager.enable = true;
}
