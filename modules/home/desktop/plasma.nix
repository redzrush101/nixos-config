{
  xdg.configFile = {
    # KDE Plasma keyboard layout: English (US, intl., with dead keys).
    "kxkbrc".text = ''
      [Layout]
      LayoutList=us
      VariantList=intl
      Use=true
    '';

    # KWallet is unused. Brave otherwise tries to generate a wallet password
    # and shows "Unable to open wallet" on every start.
    "kwalletrc".text = ''
      [Wallet]
      Enabled=false
      First Use=false

      [KSecretD]
      Enabled=false
    '';

    # Keep Brave out of the KWallet/Secret Service path entirely.
    "brave-flags.conf".text = "--password-store=basic\n";
  };
}
