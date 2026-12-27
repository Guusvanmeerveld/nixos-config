{pkgs, ...}:
pkgs.caddy.withPlugins {
  plugins = ["github.com/caddy-dns/cloudflare@v0.2.3"];
  hash = "sha256-asVtRI1AzCslxdtVIX6jOwGi38nvroDKNe3x69lg6vM=";
}
