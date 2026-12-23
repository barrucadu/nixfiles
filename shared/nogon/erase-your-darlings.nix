{ config, lib, ... }:

with lib;
let
  cfg = config.nixfiles.nogon;
  eyd = config.nixfiles.eraseYourDarlings;
in
{
  config = mkIf (cfg.enable && eyd.enable) {
    nixfiles.nogon.dataDir = "${toString eyd.persistDir}/var/lib/nogon";
  };
}
