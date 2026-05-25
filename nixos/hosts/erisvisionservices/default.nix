{
  config,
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

    services.postgresql.enable = true;
    services.postgresql.ensureDatabases = [ "erisvisionservices" ];
    services.postgresql.ensureUsers = [{
      name = "erisvisionservices";
      ensureDBOwnership = true;
    }];

    sops.secrets = genAttrs [
      "secret_key"
      "oidc_client_secret"
    ] (s: {
      owner = config.services.erisvisionservices.user;
      group = config.services.erisvisionservices.group;
      restartUnits = [ "erisvisionservices.service" ];
    });

    services.erisvisionservices = {
      enable = true;
      settings = {
        database.user = "erisvisionservices";
        database.database = "erisvisionservices";
        security.secret_key_file = config.sops.secrets."secret_key".path;
        oidc.endpoint = "https://sso.erisvisionservices.com/application/o/erisvision-services/";
        oidc.client_id = "L5EQihdj1rIpt1Uy9LhapebPU4pdT6BMuv2dVgoe";
        oidc.client_secret_file = config.sops.secrets."oidc_client_secret".path;
      };
    };

    services.nginx.enable = true;
    services.nginx.enableReload = true;
    services.nginx.virtualHosts."erisvisionservices.com" = {
      forceSSL = true;
      enableACME = true;

      locations."/" = {
        proxyPass = "http://127.0.0.1:8000";
        recommendedProxySettings = true;
      };
      locations."/static/" = {
        alias = "${config.services.erisvisionservices.staticPath}/";
      };
    };

    networking.firewall.allowedTCPPorts = [ 80 443 ];
  };
}
