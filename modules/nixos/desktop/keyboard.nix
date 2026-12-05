{ ... }:

{
  services.xserver.xkb = {
    layout = "us";
    variant = "intl";
    model = "pc105";
  };

  environment.sessionVariables = {
    XKB_DEFAULT_LAYOUT = "us";
    XKB_DEFAULT_VARIANT = "intl";
    XKB_DEFAULT_MODEL = "pc105";
  };

  # Use the XKB layout for the text consoles as well.
  console.useXkbConfig = true;
}
