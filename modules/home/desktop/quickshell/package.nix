{
  lib,
  stdenvNoCC,
  grim,
  coreutils,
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
      --replace 'grim' '${lib.getExe grim}' \
      --replace-fail '"touch"' '"${lib.getExe' coreutils "touch"}"' \
      --replace-fail '"rm"' '"${lib.getExe' coreutils "rm"}"'

    substituteInPlace $out/lockscreen/LockSurface.qml \
      --replace-fail '@accent@' '${palette.accent}'
    substituteInPlace $out/launcher/Launcher.qml \
      --replace-fail '@accent@' '${palette.accent}'

    substituteInPlace $out/bar/Bar.qml \
      --replace-fail '@accent@' '${palette.accent}' \
      --replace-fail '@niri@' '${lib.getExe niri}' \
      --replace-fail '@quickshell@' '${lib.getExe quickshell}'

    # shared type from palette.fonts
    for f in $out/bar/Bar.qml $out/launcher/Launcher.qml $out/lockscreen/LockSurface.qml; do
      substituteInPlace "$f" \
        --replace-quiet '@monoFont@' '${palette.fonts.mono}' \
        --replace-quiet '@sansFont@' '${palette.fonts.sans}'
    done
  '';
}
