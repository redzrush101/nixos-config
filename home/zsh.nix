{ lib, ... }:

{
  programs.zsh = {
    enable = true;
    defaultKeymap = "emacs";
    enableCompletion = true;

    autosuggestion = {
      enable = true;
      strategy = [
        "history"
        "completion"
      ];
      highlight = "fg=8";
    };

    syntaxHighlighting.enable = true;

    historySubstringSearch.enable = true;

    history = {
      size = 100000;
      save = 100000;
      ignoreAllDups = true;
      ignoreSpace = true;
      expireDuplicatesFirst = true;
      extended = true;
      share = true;
    };

    setOptions = [
      "AUTO_CD"
      "EXTENDED_GLOB"
      "NO_BEEP"
    ];

    shellAliases = {
      la = "ls -A";
      ll = "ls -alF";
      nfu = "cd ~/Dokumente/nixos && nix flake update";
      nhs = "nh os switch";
      nrs = "sudo nixos-rebuild switch --flake ~/Dokumente/nixos#yassin-nixos";
      cliproxyapi = "cli-proxy-api";
    };

    initContent = lib.mkAfter ''
      # Accept the inline zsh-autosuggestions suggestion with Ctrl+Space.
      bindkey '^ ' autosuggest-accept
    '';
  };

  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      command_timeout = 2000;
    };
  };
}
