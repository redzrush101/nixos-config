{
  xdg.configFile = {
    # KWallet is unused. Brave otherwise tries to generate a wallet password
    # and shows "Unable to open wallet" on every start.
    "kwalletrc".text = ''
      [Wallet]
      Enabled=false
      First Use=false

      [KSecretD]
      Enabled=false
    '';
  };
}
