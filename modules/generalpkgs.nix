{ pkgs, inputs, ... }:

{
  home.packages = with pkgs; [
    # Applications
    fastfetch
    fetch
    neovim
    yazi
    inputs.kwall.packages.${pkgs.stdenv.hostPlatform.system}.default

    # Tools
    chafa
    fd
    ffmpeg
    fish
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
    gopls
    nodejs
    pyright
    ruff
    tree-sitter
    uv
    # glow - until it updates to v3.1.0

    # Fonts
    fira-code
    geist-font
    jetbrains-mono
    nerd-fonts.symbols-only
  ];
}
