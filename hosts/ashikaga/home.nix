{ config, ... }:

let
  dotfilesDir = "${config.home.homeDirectory}/tnix/dotfiles";
  currentDir = "${config.home.homeDirectory}/tnix/hosts/ashikaga";
in
{
  imports = [
    ../../modules/corepkgs.nix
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
    "kitty".source = config.lib.file.mkOutOfStoreSymlink "${currentDir}/dotfiles/kitty";
    "btop".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/btop";
    "sway".source = config.lib.file.mkOutOfStoreSymlink "${currentDir}/dotfiles/sway";
    "fastfetch".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/fastfetch";
    "quickshell".source =
      config.lib.file.mkOutOfStoreSymlink "${currentDir}/dotfiles/quickshell";
    "yazi".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/yazi";
    "nvim".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/nvim";
    "foot".source = config.lib.file.mkOutOfStoreSymlink "${currentDir}/dotfiles/foot";
    "cava".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/cava";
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
