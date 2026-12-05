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
    username = "yassin";
    homeDirectory = "/home/yassin";
    stateVersion = "26.11";
  };
}
