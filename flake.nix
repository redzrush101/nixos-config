{
  description = "Yassin's NixOS configuration";

  inputs = {
    cachyos.url = "github:xddxdd/nix-cachyos-kernel";

    # Use the exact nixpkgs revision the CachyOS EAC kernel and signed
    # systemd-boot were built against.
    nixpkgs.follows = "cachyos/nixpkgs";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    llm-agents.url = "github:numtide/llm-agents.nix";

    easyanticheat-eos = {
      url = "github:nonetrix/eac-services-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      hostname = "yassin-nixos";
      username = "yassin";
    in
    {
      nixosConfigurations.${hostname} = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit hostname username; };
        modules = [
          inputs.nixos-hardware.nixosModules.gigabyte-b550
          inputs.cachyos.nixosModules.cachyos-eac
          inputs.cachyos.nixosModules.epic-eac
          inputs.easyanticheat-eos.nixosModules.default
          {
            nixpkgs.overlays = [ inputs.cachyos.overlays.pinned ];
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

      formatter.${system} =
        let
          inherit (nixpkgs.legacyPackages.${system}) nixfmt writeShellApplication;
        in
        writeShellApplication {
          name = "nixfmt-project";
          runtimeInputs = [ nixfmt ];
          text = ''
            if [ "$#" -eq 0 ]; then
              mapfile -d "" -t files < <(find . -type f -name '*.nix' -not -path './.git/*' -print0)
              exec nixfmt "''${files[@]}"
            fi
            exec nixfmt "$@"
          '';
        };
    };
}
