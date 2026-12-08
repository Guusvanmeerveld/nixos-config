{
  lib,
  config,
  pkgs,
  ...
}: let
  cfg = config.custom.programs.zapfast;
in {
  options = {
    custom.programs.zapfast = {
      enable = lib.mkEnableOption "Enable Zapfast whatsapp client";
    };
  };

  config = lib.mkIf cfg.enable {
    custom.wm.applications = [
      {
        inherit (config.programs.zapfast) package;
        appId = "zapfast";
        workspace = 1;
      }
    ];

    home.packages = with pkgs; [zapfast];
  };
}
