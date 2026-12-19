# Custom packages, that can be defined similarly to ones from nixpkgs
# You can build them using 'nix build .#example'
{pkgs}: rec {
  openconnect-saml = pkgs.callPackage ./openconnect-saml.nix {};

  caddy-with-plugins = pkgs.callPackage ./caddy-with-plugins.nix {};
  free-epic-games = pkgs.callPackage ./free-epic-games.nix {};

  dockerPackages = import ./docker {inherit pkgs;};

  kodiPackages = import ./kodi {inherit pkgs;};

  firefox = import ./firefox {inherit pkgs;};

  export = {
    inherit free-epic-games caddy-with-plugins openconnect-saml;
    inherit (firefox.themes) blur mono;
    inherit (kodiPackages) hue-service;
  };
}
