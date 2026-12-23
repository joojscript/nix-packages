{ appimageTools
, at-spi2-core
, bash
, bubblewrap
, coreutils
, curl
, dbus
, dejavu_fonts
, fetchurl
, findutils
, gawk
, git
, glib
, gnugrep
, gnused
, gnome-keyring
, hsetroot
, iproute2
, lib
, liberation_ttf
, libsecret
, lxterminal
, makeWrapper
, noto-fonts-color-emoji
, openbox
, procps
, socat
, stdenv
, symlinkJoin
, util-linux
, xauth
, xorg
}:

let
  version = "0.92.0";
  asset = if stdenv.isx86_64 then "OpenBot-${version}-x86_64.AppImage" else "OpenBot-${version}-arm64.AppImage";
  hash = if stdenv.isx86_64 then "sha256-8L2/J5kIkz3OFhc/GsL2pPlRKMzUjmy2AMdHPayNqWc=" else "sha256-VtKrDVpuOqlf8izN1qrGO3Z9J3BuhxuUbub95VXuPBE=";
  src = fetchurl {
    url = "https://github.com/openbot-hub/openbot/releases/download/v${version}/${asset}";
    inherit hash;
  };
  app = appimageTools.extractType2 {
    pname = "openbot-server-app";
    inherit version src;
  };
  runtimePath = lib.makeBinPath [
    bash
    bubblewrap
    coreutils
    curl
    dbus
    findutils
    gawk
    git
    gnugrep
    gnused
    gnome-keyring
    hsetroot
    iproute2
    lxterminal
    openbox
    procps
    socat
    util-linux
    xauth
    xorg.xdpyinfo
    xorg.xsetroot
    xorg.xorgserver
  ];
in
symlinkJoin {
  name = "openbot-server-${version}";
  paths = [ app ];

  nativeBuildInputs = [ makeWrapper ];

  postBuild = ''
    mkdir -p $out/bin $out/libexec/openbot-server

    cp ${./openbot-hosted-server} $out/libexec/openbot-server/openbot-hosted-server
    cp ${./openbot-hosted-update} $out/libexec/openbot-server/openbot-hosted-update
    cp ${./openbot-cli} $out/libexec/openbot-server/openbot

    substituteInPlace $out/libexec/openbot-server/openbot-hosted-update \
      --replace-fail 'INSTALL=/opt/OpenBot' "INSTALL=$out" \
      --replace-fail 'LOCK=/run/openbot-update.lock' 'LOCK=/run/openbot/update.lock'
    substituteInPlace $out/libexec/openbot-server/openbot-hosted-server \
      --replace-fail '/opt/OpenBot/hosted' "$out/libexec/openbot-server" \
      --replace-fail '/opt/OpenBot/app/openbot' "$out/openbot" \
      --replace-fail '/opt/OpenBot/app/resources/hosting/openbot-desktop' "$out/resources/hosting/openbot-desktop"
    substituteInPlace $out/libexec/openbot-server/openbot \
      --replace-fail '  local app="$INSTALL/app/openbot" inode listing sock pids pid="" holder group other own="" started parent' '  local app="${placeholder "out"}/openbot" inode listing sock pids pid="" holder group other own="" started parent' \
      --replace-fail '  update) update_command ;;' '  update) fail "OpenBot is updated through NixOS; rebuild the system instead." ;;' \
      --replace-fail '  uninstall) uninstall_command ;;' '  uninstall) fail "Disable services.openbot-server and rebuild the system instead." ;;'

    for script in $out/libexec/openbot-server/*; do
      patchShebangs "$script"
    done

    wrapProgram $out/libexec/openbot-server/openbot-hosted-server \
      --prefix PATH : ${runtimePath} \
      --prefix XDG_DATA_DIRS : ${at-spi2-core}/share:${glib}/share
    wrapProgram $out/libexec/openbot-server/openbot \
      --prefix PATH : ${runtimePath}

    ln -s $out/libexec/openbot-server/openbot $out/bin/openbot-server
    ln -s $out/libexec/openbot-server/openbot-hosted-server $out/bin/openbot-server-service
  '';

  passthru = {
    inherit app version;
    fonts = [ dejavu_fonts liberation_ttf noto-fonts-color-emoji ];
  };

  meta = {
    description = "OpenBot self-hosted server";
    homepage = "https://github.com/openbot-hub/openbot";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" "aarch64-linux" ];
    mainProgram = "openbot-server";
    maintainers = [ "joojscript" ];
  };
}
