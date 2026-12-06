{
  description = "Yassin's NixOS configuration";

  nixConfig = {
    extra-substituters = [
      "https://cache.numtide.com"
      "https://cache.lantian.pub/lantian"
    ];
    extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
    ];
  };

  inputs = {
    cachyos.url = "github:xddxdd/nix-cachyos-kernel";

    # Use the exact nixpkgs revision the CachyOS EAC kernel and signed
    # systemd-boot were built against.
    nixpkgs.follows = "cachyos/nixpkgs";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Upstream recommends keeping llm-agents' own nixpkgs pin unless the
    # system nixpkgs tracks current nixpkgs-unstable; this keeps its CI and
    # binary cache usable.
    llm-agents.url = "github:numtide/llm-agents.nix";

    easyanticheat-eos = {
      url = "github:nonetrix/eac-services-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Declarative Flatpak management, used for Sober.
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=v0.8.0";
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      hostname = "yassin-nixos";
      username = "yassin";

      # Pin tools to upstream instead of the nixpkgs releases.
      customPackagesOverlay = final: _prev: {
        iloader = final.callPackage ./pkgs/iloader { };
        mtkclient = final.callPackage ./pkgs/mtkclient { };
      };
    in
    {
      nixosConfigurations.${hostname} = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit hostname username; };
        modules = [
          inputs.nixos-hardware.nixosModules.gigabyte-b550
          inputs.cachyos.nixosModules.cachyos-eac
          inputs.easyanticheat-eos.nixosModules.default
          inputs.nix-flatpak.nixosModules.nix-flatpak
          {
            nixpkgs.overlays = [
              inputs.cachyos.overlays.pinned
              customPackagesOverlay
            ];
          }
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "backup";
            home-manager.extraSpecialArgs = {
              inherit username;
              llmAgentsPackages = inputs.llm-agents.packages.${system};
            };
            home-manager.users.${username} = import ./modules/home;
          }
          ./hosts/${hostname}
        ];
      };

      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt-tree;

      packages.${system} = {
        inherit (self.nixosConfigurations.${hostname}.pkgs) iloader mtkclient;
      };

      checks.${system} =
        let
          host = self.nixosConfigurations.${hostname};
          inherit (host.pkgs) cachyosKernels;
          ca = "${cachyosKernels.cachyos-eac-signing-key}/cachyos-eac-ca.crt";
        in
        {
          host = host.config.system.build.toplevel;
          eac-signatures = host.pkgs.runCommand "eac-signatures" { } ''
            ${host.pkgs.sbsigntool}/bin/sbverify --cert ${ca} ${host.config.system.build.kernel}/bzImage
            ${host.pkgs.sbsigntool}/bin/sbverify --cert ${ca} \
              ${host.config.systemd.package}/lib/systemd/boot/efi/systemd-bootx64.efi
            touch "$out"
          '';
        };
    };
}
