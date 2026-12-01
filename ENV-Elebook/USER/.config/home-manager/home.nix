{ pkgs, ... }:

{
  xdg.enable = true;
  nix.assumeXdg = true;
  nixpkgs.config.allowUnfree = true;

  home.username = "chander";
  home.homeDirectory = "/home/chander";
  home.stateVersion = "26.05"; # Please read the comment before changing.

  home.packages = with pkgs; [
    gnumake
    stow
    git
    vim
    eza
    bat
    lolcat
    htop
    nerd-fonts.jetbrains-mono
    nixfmt-rfc-style
    nixd
  ];

  programs.home-manager.enable = true;
  programs.fish.enable = true;

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
    historyWidget.fish.command = "";
  };

  programs.mcfly = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.direnv = {
    enable = true;
    enableFishIntegration = true;
    nix-direnv.enable = true;
  };

  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };
}
