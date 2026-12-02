{ pkgs, ... }:

{
  xdg.enable = true;
  nix.assumeXdg = true;
  nixpkgs.config.allowUnfree = true;
  news.display = "silent";

  home = {
    username = "chander";
    homeDirectory = "/home/chander";
    stateVersion = "26.05"; # Please read the comment before changing.

    packages = with pkgs; [
      gnumake
      stow
      git
      vim
      eza
      bat
      lolcat
      htop
      nerd-fonts.jetbrains-mono
      nixfmt
      nixd
    ];
  };

  programs = {
    home-manager.enable = true;
    fish.enable = true;

    fzf = {
      enable = true;
      enableFishIntegration = true;
      historyWidget.fish.command = "";
    };

    mcfly = {
      enable = true;
      enableFishIntegration = true;
    };

    direnv = {
      enable = true;
      enableFishIntegration = true;
      nix-direnv.enable = true;
    };

    zoxide = {
      enable = true;
      enableFishIntegration = true;
    };
  };

}
