{
  lib,
  config,
  pkgs,
  ...
}: let
  cfg = config.custom.programs.loupe;
in {
  options = {
    custom.programs.loupe = {
      enable = lib.mkEnableOption "Enable Loupe image viewer program";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [loupe];

    custom.wm.applications = [
      {
        desktopFile = "org.gnome.Loupe.desktop";
        mimeApps = [
          "image/png"
          "image/jpeg"
          "image/jpg"
          "image/gif"
          "image/bmp"
          "image/tiff"
          "image/webp"
          "image/svg+xml"
          "image/x-icon"
        ];
      }
    ];
  };
}
