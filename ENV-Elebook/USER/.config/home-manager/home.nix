{ pkgs, ... }:

{
  xdg.enable = true;
  nix.assumeXdg = true;
  nixpkgs.config.allowUnfree = true;
  news.display = "silent";

  fonts.fontconfig.enable = true;

  home = {
    username = "chander";
    homeDirectory = "/home/chander";
    stateVersion = "26.05";

    packages = with pkgs; [
      gnumake
      stow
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
