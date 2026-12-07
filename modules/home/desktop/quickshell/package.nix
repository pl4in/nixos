{
  lib,
  stdenvNoCC,
  grim,
}:

stdenvNoCC.mkDerivation {
  pname = "quickshell-lockscreen";
  version = "1";

  src = ./.;

  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    cp -r lockscreen $out/

    substituteInPlace $out/lockscreen/shell.qml \
      --replace 'grim' '${lib.getExe grim}'
  '';
}
