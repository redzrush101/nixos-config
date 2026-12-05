{ username, ... }:

{
  imports = [
    ./apps/ai.nix
    ./apps/desktop.nix
    ./apps/gaming.nix
    ./desktop/plasma.nix
    ./desktop/xdg.nix
    ./git.nix
    ./zsh.nix
  ];

  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.11";
  };
}
