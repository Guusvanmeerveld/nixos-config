# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{lib, ...}: {
  imports =
    [
      (lib.custom.relativeToRoot "nixos")

      # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ]
    ++ (lib.custom.umport {paths = [./minecraft];});

  boot.tmp.useTmpfs = true;

  networking = {
    hostName = "crocus";

    # We use systemd-networkd for configuring default interface
    useDHCP = false;
  };

  systemd.network = {
    enable = true;

    networks."10-wan" = {
      matchConfig.Name = "enp*";

      networkConfig = {
        DHCP = "yes";
        IPv6AcceptRA = true;

        DNSOverTLS = true;
        DNSSEC = true;
      };

      linkConfig.RequiredForOnline = "routable";
    };
  };

  services = {
    unbound = {
      enable = true;

      settings = {
        forward-zone = {
          name = "guusvanmeerveld.dev.";
          forward-addr = "10.10.10.1";
        };
      };
    };
    resolved.enable = false;

    caddy.virtualHosts =
      # Configure TLS certificates for all subdomains
      {
        "*.crocus.guusvanmeerveld.dev" = {
          extraConfig = ''
            tls {
              dns cloudflare {$CF_API_TOKEN}
            }
          '';
        };
      };
  };

  custom = {
    users."guus" = {
      isSuperUser = true;

      homeManager = {
        enable = true;

        config = ./guus/home.nix;
      };

      ssh.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBe0+LH36GZnNZESUxkhLKSQ0BucJbPL4UARfTwwczSq guus@desktop"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINtf3QLEGFwNipavG1GIuX122Wy0zhh6kl0yEOGp8UTW guus@laptop"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB07nFBwusgZ/teTPodEkQkwo9A3cHGN+D9TuJ6SC/HF guus@thuisthuis"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIN/xxHZBPK+bPbQRiEEGmufiEpLm2AqLTPVKs+3x7qJB guus@phone"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILeMun+e0fe1B+YeSsGb8lxyDDQfhGmnlTOcKncuVoOL guus@framework-13"
      ];
    };

    certificates.enable = true;

    networking.wireguard = {
      enable = true;

      networks = {
        "garden" = {
          enable = true;
        };
      };
    };

    virtualisation.podman.enable = true;

    services = {
      caddy = {
        enable = true;
        openFirewall = true;

        ipFilter = {
          enable = true;

          # Don't let anyone but my personal devices access these domains
          virtualHosts = let
            whitelist = ["10.10.10.2" "10.10.10.4" "10.10.10.6" "10.10.10.12"];
          in [
            {
              inherit whitelist;
              domain = "https://uptime.crocus.guusvanmeerveld.dev";
            }
          ];
        };
      };

      beszel.agent = {
        enable = true;
        openFirewall = true;
      };

      openssh.enable = true;
      fail2ban.enable = true;

      # Enable restic backups of all services that support it.
      restic.client.enable = true;

      mail-server = {
        enable = true;
        openFirewall = true;

        mailDomain = "guusvanmeerveld.dev";

        users = {
          "guus" = {
            aliases = [
              "@guusvanmeerveld.dev"
            ];
          };

          "bitwarden" = {
            sendOnly = true;
          };
        };

        smtpRelay = {
          enable = true;

          domain = "smtp.email.eu-amsterdam-1.oci.oraclecloud.com";

          secretsFile = "/secrets/mail-server/relay";
        };
      };

      uptime-kuma = {
        enable = true;

        port = 8001;

        caddy.url = "https://uptime.crocus.guusvanmeerveld.dev";
      };

      ntfy = {
        enable = true;
        isPubliclyAccessible = true;

        port = 8002;

        caddy.url = "https://ntfy.guusvanmeerveld.dev";
      };
    };

    programs = {
      zsh.enable = true;
      sudo-rs.enable = true;
    };
  };

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "23.11";
}
