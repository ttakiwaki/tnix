{ pkgs, ... }:

{
  home.packages = with pkgs; [
    # Applications
    fetch

    # Tools
    ffmpeg

    # Development
    emmet-language-server
    nodejs
    oxlint
    pyright
    ruff
    tailwindcss-language-server
    uv
    vscode-langservers-extracted
    vtsls
    # glow - until it updates to v3.1.0
  ];
}
