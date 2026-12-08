{
  lib,
  stdenvNoCC,
  grim,
  wpaperd,
  niri,
  quickshell,
  palette,
}:

stdenvNoCC.mkDerivation {
  pname = "quickshell-config";
  version = "1";

  src = ./.;

  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    cp -r lockscreen launcher bar $out/

    substituteInPlace $out/lockscreen/shell.qml \
      --replace 'grim' '${lib.getExe grim}'

    substituteInPlace $out/lockscreen/LockSurface.qml \
      --replace-fail '@accent@' '${palette.accent}' \
      --replace-fail '@wpaperctl@' '${lib.getExe' wpaperd "wpaperctl"}'

    substituteInPlace $out/launcher/Launcher.qml \
      --replace-fail '@accent@' '${palette.accent}'

    substituteInPlace $out/bar/Bar.qml \
      --replace-fail '@accent@' '${palette.accent}' \
      --replace-fail '@niri@' '${lib.getExe niri}' \
      --replace-fail '@quickshell@' '${lib.getExe quickshell}'
  '';
}
