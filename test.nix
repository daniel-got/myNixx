{ pkgs ? import <nixpkgs> {} }:
let
  hm = import (fetchTarball "https://github.com/nix-community/home-manager/archive/master.tar.gz") { inherit pkgs; };
in
hm.lib.homeManagerConfiguration {
  inherit pkgs;
  modules = [
    {
      home.username = "test";
      home.homeDirectory = "/tmp/test";
      home.stateVersion = "24.05";
      programs.neovim.enable = true;
      xdg.configFile."nvim/init.lua".enable = pkgs.lib.mkForce false;
    }
  ];
}
