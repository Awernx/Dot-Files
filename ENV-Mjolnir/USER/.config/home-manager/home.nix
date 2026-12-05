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
      vim
      eza
      bat
      lolcat
      htop
      rclone
      gh
    ];
  };

  programs = {
    home-manager.enable = true;
    fish.enable = true;
    git.enable = true;
    mcfly.enable = true;
    zoxide.enable = true;

    fzf = {
      enable = true;
      historyWidget.fish.command = "";
    };

    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };
  };
}
