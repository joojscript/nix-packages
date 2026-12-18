{ stdenvNoCC
, fetchurl
, lib
, unzip
, makeWrapper
, libappindicator
, gtk3
, glib
, nss
, nspr
, alsa-lib
, mesa
, libdrm
, libxkbcommon
, libxcb
, libX11
, libXext
, libXi
, libXrandr
, libXcursor
, libXinerama
}:

stdenvNoCC.mkDerivation rec {
  pname = "balena-etcher";
  version = "2.1.12";

  src = fetchurl {
    url = "https://github.com/balena-io/etcher/releases/download/v${version}/Etcher-linux-x64-${version}.zip";
    hash = "sha256-YGLG5Q53FtYCUG+gVoVX4sZtl/g5oPDIC3sdxIka19s=";
  };

  nativeBuildInputs = [ unzip makeWrapper ];
  runtimeLibs = lib.makeLibraryPath [
    libappindicator
    gtk3
    glib
    nss
    nspr
    alsa-lib
    mesa
    libdrm
    libxkbcommon
    libxcb
    libX11
    libXext
    libXi
    libXrandr
    libXcursor
    libXinerama
  ];

  installPhase = ''
        runHook preInstall
        mkdir -p $out/bin $out/share/applications $out/share/pixmaps
        cp -r Etcher-linux-x64 $out/share/balena-etcher
        makeWrapper $out/share/balena-etcher/balenaEtcher $out/bin/balena-etcher \
          --set LD_LIBRARY_PATH "${runtimeLibs}:$out/share/balena-etcher"
        cat > $out/share/applications/balena-etcher.desktop <<EOF
    [Desktop Entry]
    Type=Application
    Name=Balena Etcher
    Exec=$out/bin/balena-etcher %F
    Icon=balena-etcher
    Comment=Flash OS images to SD cards & USB drives
    Categories=Utility;
    EOF
        if [ -f $out/share/balena-etcher/balenaEtcher.png ]; then
          cp $out/share/balena-etcher/balenaEtcher.png $out/share/pixmaps/balena-etcher.png
        fi
        runHook postInstall
  '';

  meta = {
    description = "Flash OS images to SD cards & USB drives, safely and easily";
    homepage = "https://etcher.balena.io/";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "balena-etcher";
    maintainers = [ "joojscript" ];
  };
}
