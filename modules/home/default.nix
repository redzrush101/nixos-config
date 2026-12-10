{
  username,
  lib,
  enableGaming ? true,
  ...
}:

{
  imports = [
    ./apps/ai.nix
    ./apps/cliproxyapi.nix
    ./apps/desktop.nix
    ./desktop/xdg.nix
    ./git.nix
    ./zsh.nix
  ]
  ++ lib.optionals enableGaming [ ./apps/gaming.nix ];

  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.11";
  };
}
