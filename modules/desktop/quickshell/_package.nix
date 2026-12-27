{
  lib,
  stdenvNoCC,
  grim,
  coreutils,
  glib,
  niri,
  systemd,
  quickshell,
  palette,
  howdy,
}:

stdenvNoCC.mkDerivation {
  pname = "quickshell-config";
  version = "1";

  # only the QML, so editing the nix files next to it doesn't rebuild this
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./bar
      ./launcher
      ./lockscreen
    ];
  };

  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    cp -r lockscreen launcher bar $out/

    substituteInPlace $out/lockscreen/shell.qml \
      --replace 'grim' '${lib.getExe grim}' \
      --replace-fail '"touch"' '"${lib.getExe' coreutils "touch"}"' \
      --replace-fail '"rm"' '"${lib.getExe' coreutils "rm"}"'

    substituteInPlace $out/lockscreen/LockSurface.qml \
      --replace-fail '@accent@' '${palette.accent}'
    substituteInPlace $out/lockscreen/pam/face.conf \
      --replace-fail '@pamHowdy@' '${howdy}/lib/security/pam_howdy.so'
    substituteInPlace $out/launcher/Launcher.qml \
      --replace-fail '@accent@' '${palette.accent}' \
      --replace-fail '@systemdRun@' '${lib.getExe' systemd "systemd-run"}'

    substituteInPlace $out/bar/Bar.qml \
      --replace-fail '@accent@' '${palette.accent}' \
      --replace-fail '@gdbus@' '${lib.getExe' glib "gdbus"}' \
      --replace-fail '@niri@' '${lib.getExe niri}' \
      --replace-fail '@quickshell@' '${lib.getExe quickshell}'

    substituteInPlace $out/bar/Notifications.qml \
      --replace-fail '@niri@' '${lib.getExe niri}'
    substituteInPlace $out/bar/Readout.qml \
      --replace-fail '@accent@' '${palette.accent}'

    # shared type from palette.fonts
    for f in $out/bar/Bar.qml $out/bar/Readout.qml $out/launcher/Launcher.qml $out/lockscreen/LockSurface.qml; do
      substituteInPlace "$f" \
        --replace-quiet '@monoFont@' '${palette.fonts.mono}' \
        --replace-quiet '@sansFont@' '${palette.fonts.sans}'
    done
  '';
}
