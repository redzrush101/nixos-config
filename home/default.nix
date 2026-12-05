{
  imports = [
    ./apps.nix
    ./git.nix
    ./plasma.nix
    ./zsh.nix
  ];

  home = {
    username = "yassin";
    homeDirectory = "/home/yassin";
    stateVersion = "26.11";
  };
}
