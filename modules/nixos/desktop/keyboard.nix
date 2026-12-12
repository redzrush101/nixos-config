{
  xkbLayout ? "us",
  xkbVariant ? "intl",
  ...
}:

let
  layout = xkbLayout;
  variant = xkbVariant;
  model = "pc105";
in
{
  services.xserver.xkb = { inherit layout variant model; };

  # Use the same XKB layout for the text consoles.
  console.useXkbConfig = true;

  # System-wide Plasma/KWin default. A user can override this by creating
  # ~/.config/kxkbrc, which is no longer managed by Home Manager.
  environment.etc."xdg/kxkbrc".text = ''
    [Layout]
    LayoutList=${layout}
    VariantList=${variant}
    Use=true
  '';
}
