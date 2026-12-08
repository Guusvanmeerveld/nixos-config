{
  lib,
  config,
  pkgs,
  ...
}: let
  cfg = config.custom.programs.nautilus;

  package = pkgs.nautilus;
in {
  options = {
    custom.programs.nautilus = {
      enable = lib.mkEnableOption "Enable Nautilus file explorer";
    };
  };

  config = lib.mkIf cfg.enable {
    custom.wm.applications = [
      {
        inherit package;
        keybind = "$mod+e";
        appId = "org.gnome.Nautilus";
        desktopFile = "org.gnome.Nautilus.desktop";
        mimeApps = ["inode/directory"];
      }
    ];

    home.packages = [
      package
    ];
  };
}
