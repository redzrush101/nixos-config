{
  lib,
  stdenv,
  fetchzip,
  autoPatchelfHook,
  copyDesktopItems,
  makeDesktopItem,
  makeWrapper,
  udevCheckHook,
  dbus,
  fontconfig,
  freetype,
  glib,
  libICE,
  libSM,
  libX11,
  libXau,
  libXdmcp,
  libXext,
  libXrender,
  libxcb,
  zlib,
}:

stdenv.mkDerivation {
  pname = "sp-flash-tool";
  version = "5.2228";

  src = fetchzip {
    url = "https://cdn.spflashtools.com/wp-content/uploads/SP_Flash_Tool_v5.2228_Linux.zip";
    hash = "sha256-kQ6ir2XCViwZNmxzPo/aWVg+xP0WAYyQk9dCWfYPNRM=";
    stripRoot = false;
  };

  __structuredAttrs = true;
  strictDeps = true;

  nativeBuildInputs = [
    autoPatchelfHook
    copyDesktopItems
    makeWrapper
    udevCheckHook
  ];

  buildInputs = [
    dbus
    fontconfig
    freetype
    glib
    libICE
    libSM
    libX11
    libXau
    libXdmcp
    libXext
    libXrender
    libxcb
    zlib
  ];

  # The bundled Qt4 libraries reference each other by bare soname
  # (libQtCore.so.4, ...). autoPatchelfHook finds them in $out, but they
  # live under share/sp-flash-tool, so keep that directory on the RUNPATH.
  # FlashToolV6 (Qt5) drops the bundled Qt entirely; v5 cannot, Qt4 is gone
  # from nixpkgs.

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/sp-flash-tool
    cp -r "$src/SP_Flash_Tool_v5.2228_Linux/." $out/share/sp-flash-tool/
    chmod -R u+w $out/share/sp-flash-tool

    # Drop Windows-only / distro-specific leftovers. Keep lib/ and plugins/
    # (bundled Qt4, removed from nixpkgs) and the DA/agent binaries.
    rm -rf \
      "$out/share/sp-flash-tool/Driver" \
      "$out/share/sp-flash-tool/lib/pkgconfig"
    rm -f \
      "$out/share/sp-flash-tool/"*.url \
      "$out/share/sp-flash-tool/Driver"*.url \
      "$out/share/sp-flash-tool/flash_tool.sh" \
      "$out/share/sp-flash-tool/modemmanagercmd.sh" \
      "$out/share/sp-flash-tool/99-ttyacms.rules"

    # Drop image-format plugins whose system libs are long gone from nixpkgs
    # (libjpeg.so.62, libmng.so.1, libtiff.so.4) or whose Qt module was never
    # shipped (libQtSvg.so.4 for libqsvg.so). They only decode GUI icons, the
    # flasher itself needs none of them. Keep qgif/qico.
    rm -f \
      "$out/share/sp-flash-tool/plugins/imageformats/libqjpeg.so" \
      "$out/share/sp-flash-tool/plugins/imageformats/libqmng.so" \
      "$out/share/sp-flash-tool/plugins/imageformats/libqsvg.so" \
      "$out/share/sp-flash-tool/plugins/imageformats/libqtiff.so"

    chmod +x "$out/share/sp-flash-tool/flash_tool" "$out/share/sp-flash-tool/bin/assistant"

    # udev rules for unprivileged flashing. Upstream only ships the
    # ModemManager ignore line; add uaccess/MODE rules for the USB device
    # nodes (0e8d MediaTek, 1004 MediaTek composite per usb_setting.xml) and
    # their /dev/ttyACM* VCOM ports so a normal (seated) user can flash
    # without sudo or manual chmod. Narrow ATTRS matches avoid the
    # overly-broad KERNEL=="ttyACM*" MODE="0666" rule some guides suggest.
    mkdir -p $out/lib/udev/rules.d
    cat > $out/lib/udev/rules.d/69-sp-flash-tool.rules <<'EOF'
    # MediaTek BootROM / Preloader USB device nodes
    SUBSYSTEM=="usb", ATTR{idVendor}=="0e8d", MODE="0660", GROUP="plugdev", TAG+="uaccess"
    SUBSYSTEM=="usb", ATTR{idVendor}=="1004", MODE="0660", GROUP="plugdev", TAG+="uaccess"
    # MediaTek Preloader / DA VCOM serial ports (/dev/ttyACM*)
    SUBSYSTEM=="tty", ATTRS{idVendor}=="0e8d", MODE="0660", GROUP="plugdev", TAG+="uaccess"
    SUBSYSTEM=="tty", ATTRS{idVendor}=="1004", MODE="0660", GROUP="plugdev", TAG+="uaccess"
    # Keep ModemManager from grabbing the preloader ports (upstream 99-ttyacms.rules)
    ATTRS{idVendor}=="0e8d", ENV{ID_MM_DEVICE_IGNORE}="1"
    ATTRS{idVendor}=="1004", ENV{ID_MM_DEVICE_IGNORE}="1"
    EOF

    # Icon: upstream ships none for Linux. This is a 1:1 vector replica of
    # the IDI_APPICON resource in the Windows flash_tool.exe (green
    # android robot), extracted with wrestool and converted to SVG rects.
    install -Dm444 ${./sp-flash-tool.svg} $out/share/icons/hicolor/scalable/apps/sp-flash-tool.svg

    # Wrap the binary. flash_tool expects its data files (platform.xml,
    # option.ini, DA binaries, libflashtool*.so) next to the executable and
    # Qt plugins under plugins/, so run it from its own directory with the
    # bundled lib/ first on LD_LIBRARY_PATH.
    makeWrapper $out/share/sp-flash-tool/flash_tool $out/bin/sp-flash-tool \
      --chdir "$out/share/sp-flash-tool" \
      --prefix LD_LIBRARY_PATH : "$out/share/sp-flash-tool:$out/share/sp-flash-tool/lib" \
      --prefix QT_PLUGIN_PATH : "$out/share/sp-flash-tool/plugins"

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "sp-flash-tool";
      desktopName = "SP Flash Tool";
      genericName = "Firmware Flasher";
      comment = "Flash firmware on MediaTek (MTK) devices";
      exec = "sp-flash-tool";
      icon = "sp-flash-tool";
      categories = [
        "Settings"
        "HardwareSettings"
      ];
      keywords = [
        "MediaTek"
        "MTK"
        "flash"
        "firmware"
        "SPFlashTool"
      ];
      startupWMClass = "flash_tool";
    })
  ];

  meta = {
    description = "SP Flash Tool, MediaTek (MTK) firmware flashing utility";
    homepage = "https://spflashtools.com/category/linux";
    downloadPage = "https://spflashtools.com/category/linux";
    license = lib.licenses.unfree;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "sp-flash-tool";
  };
}
