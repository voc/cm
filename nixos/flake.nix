{
  description = "c3voc nixOS config management";

  inputs.nixpkgs-unstable.url = "nixpkgs/nixos-unstable";
  inputs.nixpkgs.url = "nixpkgs/nixos-25.11";
  inputs.erisvisionservices = {
    url = "git+https://forgejo.c3voc.de/voc/erisvisionservices";
    inputs.nixpkgs.follows = "/nixpkgs";
    inputs.flake-utils.follows = "/flake-utils";
  };
  inputs.flake-utils.url = "github:numtide/flake-utils";
  inputs.sops-nix = {
    url = "github:Mic92/sops-nix";
    inputs.nixpkgs.follows = "/nixpkgs";
  };
  inputs.home-manager = {
    url = "github:nix-community/home-manager/release-25.11";
    inputs.nixpkgs.follows = "/nixpkgs";
  };
  inputs.nixos-mailserver = {
    url = "gitlab:simple-nixos-mailserver/nixos-mailserver/nixos-25.11";
    inputs.nixpkgs.follows = "/nixpkgs";
    inputs.flake-compat.follows = "flake-compat";
  };
  inputs.authentik-nix = {
    url = "github:nix-community/authentik-nix";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.flake-utils.follows = "flake-utils";
  };
  inputs.nixos-generators = {
    url = "github:nix-community/nixos-generators";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.flake-compat = {
    url = "github:edolstra/flake-compat";
    flake = false;
  };
  inputs.disko = {
    url = "github:nix-community/disko";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.viri-matrix = {
    url = "git+https://forgejo.c3voc.de/voc/viri-matrix";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.alertmanager-mqtt = {
    url = "git+https://forgejo.c3voc.de/voc/alertmanager-mqtt";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.voc-telemetry = {
    url = "git+https://forgejo.c3voc.de/voc/voc-telemetry";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.flake-utils.follows = "flake-utils";
  };
  outputs = { self, nixpkgs, flake-utils, sops-nix, home-manager, flake-compat, disko, ... }@inputs: (
    let
      pkgs'' = base: system: import base {
        inherit system;
        overlays = with nixpkgs.lib; mapAttrsToList (name: _: import ./overlays/${name}) (
          filterAttrs (name: type: type == "directory") (builtins.readDir ./overlays)
        );
      };

      pkgs' = pkgs'' nixpkgs;
      pkgs-unstable' = pkgs'' inputs.nixpkgs-unstable;
    in (
    {
      colmena = {
        meta = {
          nixpkgs = pkgs' "x86_64-linux";
          specialArgs = { inherit inputs; };
        };

        defaults = { config, lib, name, ... }: {
          imports = [
            (./hosts + "/${name}")

            ./modules/fieldpoc
            ./modules/nftables
            ./modules/yate
            ./modules/voc-nebula
            ./modules/voc-consul
            ./modules/monitoring-client
            ./modules/nginx-viewcounter
            ./modules/voc-telemetry
            ./modules/upload-server
            ./modules/upload-proxy
            ./modules/stream-transcode
            ./modules/srtrelay
            ./modules/rtmp-auth
            ./modules/voc-ingest
            ./modules/voc-knot
            ./modules/voc-mirrorbits

            ./profiles/base

            sops-nix.nixosModules.sops
            home-manager.nixosModules.home-manager
            disko.nixosModules.disko
            inputs.erisvisionservices.nixosModules.default
          ];

          deployment = {
            targetHost = lib.mkDefault "${config.networking.hostName}.${config.networking.domain}";
            targetUser = lib.mkDefault null;
          };
          networking.hostName = name;
          sops.defaultSopsFile = ./hosts + "/${name}/secrets.yaml";
        };
      } // import ./hosts.nix;
      proxmoxImages = {
        base = inputs.nixos-generators.nixosGenerate {
          pkgs = pkgs' "x86_64-linux";
          format = "proxmox";
          modules = [
            ./profiles/proxmox-image.nix
            ./profiles/base
            sops-nix.nixosModules.sops
            home-manager.nixosModules.home-manager
          ];
          specialArgs = {
            name = "base";
          };
        };
      };
    } //  flake-utils.lib.eachSystem ([ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"]) (system: let
      pkgs = pkgs' system;
      pkgs-unstable = pkgs-unstable' system;
    in {
      devShells.default = pkgs.mkShell {
        buildInputs = with pkgs; [
          age
          pkgs-unstable.colmena
          git
          sops
          nebula
          sops-nix.packages.${system}.sops-init-gpg-key
          pkgs-unstable.nurl
          pkgs-unstable.git-lfs
          ssh-to-age
        ];
      };
    }))
  );
}
