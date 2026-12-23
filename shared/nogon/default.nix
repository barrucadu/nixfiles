# [nogon][] is a locally hosted search engine, with a browser plugin to make it
# easy to index things as you find them.
#
# **Backups:** contents of the `dataDir`.
#
# **Erase your darlings:** overrides the `dataDir`.
#
# [nogon]: https://nogon.org/
{ config, lib, pkgs, ... }:

with lib;
let
  cfg = config.nixfiles.nogon;

  oidc_config = {
    client_id = cfg.oidc.clientId;
    configuration_url = "${cfg.oidc.authUrl}/.well-known/openid-configuration";
  };
in
{
  imports = [
    ./erase-your-darlings.nix
    ./options.nix
  ];

  config = mkIf cfg.enable {
    services.nogon = {
      enable = true;
      port = cfg.port;
      user = "nogon";
      group = "nogroup";
      dataDir = config.users.users.nogon.home;
      environmentFile = cfg.environmentFile;
      settings = {
        app = {
          public = true;
          redirect_on_no_results = false;
          user_handling = true;
        };
        server = {
          base_url = "http${optionalString cfg.https "s"}://${cfg.domain}";
          oauth_only = cfg.oidc.enable;
          oauth.oidc = if cfg.oidc.enable then oidc_config else { };
        };
      };
    };
    systemd.services.nogon.serviceConfig.ReadWritePaths = config.users.users.nogon.home;

    users.users.nogon = {
      uid = 983;
      group = "nogroup";
      home = cfg.dataDir;
      createHome = true;
      isSystemUser = true;
    };

    nixfiles.restic-backups.backups.nogon = {
      prepareCommand = ''
        /run/wrappers/bin/sudo ${pkgs.systemd}/bin/systemctl stop nogon
      '';
      cleanupCommand = ''
        /run/wrappers/bin/sudo ${pkgs.systemd}/bin/systemctl start nogon
      '';
      paths = [
        config.users.users.nogon.home
      ];
    };
    nixfiles.restic-backups.sudoRules = [
      { command = "${pkgs.systemd}/bin/systemctl stop nogon"; }
      { command = "${pkgs.systemd}/bin/systemctl start nogon"; }
    ];
  };
}
