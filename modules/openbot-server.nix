{ config, lib, pkgs, ... }:

let
  cfg = config.services.openbot-server;
  displaySizeType = lib.types.strMatching "[0-9]+x[0-9]+";
in
{
  options.services.openbot-server = {
    enable = lib.mkEnableOption "OpenBot self-hosted server";

    package = lib.mkPackageOption pkgs "openbot-server" { };

    user = lib.mkOption {
      type = lib.types.str;
      default = "openbot";
      description = "User under which OpenBot and its agents run.";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "openbot";
      description = "Group under which OpenBot runs.";
    };

    displaySize = lib.mkOption {
      type = displaySizeType;
      default = "1280x800";
      example = "1920x1080";
      description = "Resolution of the virtual display used by computer-use agents.";
    };

    authApiUrl = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "https://api.openbot.run";
      description = "Optional alternate HTTPS OpenBot authentication API origin.";
    };

    memoryMax = lib.mkOption {
      type = lib.types.str;
      default = "90%";
      description = "systemd MemoryMax value for OpenBot and its agents.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.authApiUrl == null || lib.hasPrefix "https://" cfg.authApiUrl;
        message = "services.openbot-server.authApiUrl must use HTTPS.";
      }
      {
        assertion =
          let
            dimensions = map lib.toInt (lib.splitString "x" cfg.displaySize);
          in
          lib.length dimensions == 2 && lib.all (dimension: dimension >= 640 && dimension <= 2576) dimensions;
        message = "services.openbot-server.displaySize dimensions must each be between 640 and 2576 pixels.";
      }
    ];

    users.groups.${cfg.group} = { };
    users.users.${cfg.user} = {
      isSystemUser = true;
      inherit (cfg) group;
      home = "/var/lib/openbot";
      createHome = true;
      shell = pkgs.bashInteractive;
    };

    environment.systemPackages = [ cfg.package ];
    fonts.packages = cfg.package.fonts;

    systemd.tmpfiles.rules = [
      "d /var/lib/openbot 0700 ${cfg.user} ${cfg.group} -"
      "d /srv/openbot-hosted 0700 ${cfg.user} ${cfg.group} -"
      "d /srv/openbot-hosted/keyrings 0700 ${cfg.user} ${cfg.group} -"
      "d /var/lib/openbot/.config 0700 ${cfg.user} ${cfg.group} -"
      "d /var/lib/openbot/.config/openbot-hosted 0700 ${cfg.user} ${cfg.group} -"
    ];

    systemd.services.openbot = {
      description = "OpenBot self-hosted server";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];

      environment = {
        XDG_RUNTIME_DIR = "/run/openbot";
        TMPDIR = "/var/tmp";
        OPENBOT_SERVICE_UMASK = "1";
        OPENBOT_DISPLAY_SIZE = cfg.displaySize;
      } // lib.optionalAttrs (cfg.authApiUrl != null) {
        OPENBOT_AUTH_API_URL = cfg.authApiUrl;
      };

      serviceConfig = {
        User = cfg.user;
        Group = cfg.group;
        RuntimeDirectory = "openbot";
        RuntimeDirectoryMode = "0700";
        UMask = "0077";
        ExecStart = "${cfg.package}/bin/openbot-server-service";
        ExecStop = "${cfg.package}/bin/openbot-server-service --stop";
        Restart = "always";
        RestartSec = 10;
        RestartPreventExitStatus = 78;
        TimeoutStopSec = 120;
        MemoryMax = cfg.memoryMax;
        OOMScoreAdjust = -500;
        OOMPolicy = "continue";
        Delegate = true;
      };
    };
  };
}
