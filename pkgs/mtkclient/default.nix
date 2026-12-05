{
  lib,
  copyDesktopItems,
  fetchFromGitHub,
  gcc-arm-embedded,
  makeDesktopItem,
  python3Packages,
  udevCheckHook,
}:

# Pinned to upstream main as of 2026-11-25. Update the rev/hash with:
#   nix flake prefetch --json github:bkerler/mtkclient/<rev>
python3Packages.buildPythonApplication rec {
  pname = "mtkclient";
  version = "2.1.4.1-unstable-2026-11-25";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "bkerler";
    repo = "mtkclient";
    rev = "f591dcffa90684ea6e6973c373dd06a8a0a5c640";
    hash = "sha256-MP29qwbW4eesneSBSspMGk251UYroUeFRbg2k7pLXCQ=";
  };

  build-system = [ python3Packages.hatchling ];

  dependencies = with python3Packages; [
    colorama
    mfusepy
    pycryptodome
    pycryptodomex
    pyserial
    pyside6
    pyusb
    shiboken6
  ];

  nativeBuildInputs = [
    udevCheckHook
    copyDesktopItems

    # Dependencies for stage1 kamakiri payloads
    gcc-arm-embedded
  ];

  pythonImportsCheck = [ "mtkclient" ];

  # Build on-device payloads from source before assembling into a python package.
  preBuild = ''
    make -C src/stage1
  '';

  # Upstream's 52-mtk.rules uses MODE="0666" + uaccess, so BROM/preloader
  # devices can be accessed without root. 50-android.rules is covered by
  # systemd 258 or newer and 51-edl.rules only applies to Qualcomm devices.
  postInstall = ''
    install -Dm444 Setup/Linux/52-mtk.rules -t $out/lib/udev/rules.d

    for size in 32 64 256 512; do
      install -Dm444 mtkclient/gui/images/logo_$size.png \
        $out/share/icons/hicolor/''${size}x''${size}/apps/mtkclient.png
    done
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "mtkclient";
      desktopName = "MTKClient";
      comment = "Mediatek Flash and Repair Utility";
      exec = "mtk_gui";
      icon = "mtkclient";
      categories = [
        "Development"
      ];
    })
  ];

  meta = {
    description = "MTK reverse engineering and flash tool";
    homepage = "https://github.com/bkerler/mtkclient";
    mainProgram = "mtk";
    license = lib.licenses.gpl3;
    sourceProvenance = with lib.sourceTypes; [
      # loaders, preloaders and exploit payloads
      binaryFirmware
      # everything else
      fromSource
    ];
  };
}
