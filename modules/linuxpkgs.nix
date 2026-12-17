{ pkgs, ... }:

{
  home.packages = with pkgs; [
    # Applications
    btop-cuda
  ];
}

