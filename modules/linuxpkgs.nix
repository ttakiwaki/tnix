{ pkgs, ... }:

{
  home.packages = with pkgs; [
    # Applications
    cliphist
  ];
}

