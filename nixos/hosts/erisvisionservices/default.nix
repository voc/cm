{
  lib,
  modulesPath,
  pkgs,
  ...
}:

with lib;

let
in
{
  imports = [
    "${modulesPath}/virtualisation/proxmox-image.nix"
    ../../profiles/server
  ];
  config = {
    nixpkgs.config.allowBroken = true;
    system.stateVersion = "23.11"; # do not touch

    networking.hostName = lib.mkOverride 1 "erisvisionservices";
    networking.domain = "com";

    services.erisvisionservices = {
      enable = true;
    };
  };
}
