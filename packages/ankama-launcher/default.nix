{ appimageTools, fetchurl, lib }:

appimageTools.wrapType2 rec {
  pname = "ankama-launcher";
  version = "3.15.21";
  src = fetchurl {
    url = "https://launcher.cdn.ankama.com/installers/production/Ankama%20Launcher-Setup-x86_64.AppImage";
    hash = "sha256-FBse1Ux9oRgIz3uGJxWRQ309QIXOYiO0/Eo3Byi9wos=";
  };
  extraInstallCommands = ''
        mkdir -p $out/share/applications
        cat > $out/share/applications/ankama-launcher.desktop <<EOF
    [Desktop Entry]
    Name=Ankama Launcher
    Exec=ankama-launcher
    Type=Application
    Categories=Game;
    EOF
  '';
  meta = {
    description = "Ankama game launcher";
    homepage = "https://www.ankama.com/en/launcher";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ankama-launcher";
    maintainers = [ "joojscript" ];
  };
}
