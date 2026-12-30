{ pkgs, inputs, ... }:

{
  imports = [ ./herdr.nix ];

  home.packages = with pkgs; [
    # Applications
    fastfetch
    neovim
    yazi
    inputs.kwall.packages.${pkgs.stdenv.hostPlatform.system}.default

    # Tools
    chafa
    fd
    fzf
    git-lfs
    imagemagick
    jq
    ripgrep
    tree
    zsh-autosuggestions
    zsh-syntax-highlighting

    # Development
    nixd
    go
    golangci-lint
    gopls
    tree-sitter

    # Fonts
    fira-code
    geist-font
    jetbrains-mono
    iosevka
    nerd-fonts.symbols-only
  ];
}
