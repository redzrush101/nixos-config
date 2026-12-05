{
  programs.git = {
    enable = true;

    settings = {
      user.name = "yassin";
      user.email = "yassinrsocial@proton.me";
      init.defaultBranch = "main";
      pull.rebase = false;
    };
  };

  # Enabling gh also installs it and configures it as the git credential
  # helper for github.com and gist.github.com.
  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
  };
}
