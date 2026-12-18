{ appimageTools
, fetchurl
, lib
, stdenv
}:

let
  version = "0.92.0";
  asset = if stdenv.isx86_64 then "OpenBot-${version}-x86_64.AppImage" else "OpenBot-${version}-arm64.AppImage";
  hash = if stdenv.isx86_64 then "sha256-8L2/J5kIkz3OFhc/GsL2pPlRKMzUjmy2AMdHPayNqWc=" else "sha256-VtKrDVpuOqlf8izN1qrGO3Z9J3BuhxuUbub95VXuPBE=";
in
appimageTools.wrapType2 rec {
  pname = "openbot";
  inherit version;
  src = fetchurl {
    url = "https://github.com/openbot-hub/openbot/releases/download/v${version}/${asset}";
    inherit hash;
  };

  extraInstallCommands = ''
        mkdir -p $out/share/applications $out/share/icons/hicolor/256x256/apps
        cp ${./icon.png} $out/share/icons/hicolor/256x256/apps/openbot.png
        cat > $out/share/applications/openbot.desktop <<EOF
    [Desktop Entry]
    Name=OpenBot
    Comment=OpenBot desktop application
    Exec=openbot
    Icon=openbot
    Type=Application
    Categories=Utility;
    EOF
  '';

  meta = {
    description = "OpenBot desktop application";
    homepage = "https://openbot.run/pt";
    downloadPage = "https://openbot.run/download/linux";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" "aarch64-linux" ];
    mainProgram = "openbot";
    maintainers = [ "joojscript" ];
  };
}
