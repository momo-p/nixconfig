{
  lib,
  pkgs,
  username,
  ...
}: {
  imports = [
    ../../home-manager/1password.nix

    ../../home-manager/editor/nixvim
    ../../home-manager/editor/vscodium
    ../../home-manager/editor/ignore
    ../../home-manager/desktop
    ../../home-manager/development/android.nix
    ../../home-manager/development/hoppscotch.nix
    ../../home-manager/cli
    ../../home-manager/gaming
    ../../home-manager/media
    ../../home-manager/notes
  ];

  home.username = "${username}";
  home.homeDirectory = "/home/${username}";
  home.stateVersion = "24.11";

  home.packages = with pkgs; [
    anki

    discord
    firefox-devedition
    (google-chrome.override {commandLineArgs = "--ozone-platform=x11";})
  ];

  home.sessionVariables = {
    EDITOR = "nvim";
  };

  services = {
    udiskie = {
      enable = true;
      tray = "never";
    };
  };

  programs.home-manager.enable = true;
}
