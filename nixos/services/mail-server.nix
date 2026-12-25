{
  inputs,
  config,
  lib,
  ...
}: let
  cfg = config.custom.services.mail-server;
in {
  imports = [inputs.simple-nixos-mailserver.nixosModules.default];

  options = {
    custom.services.mail-server = let
      inherit (lib) mkEnableOption mkOption types;
    in {
      enable = mkEnableOption "Enable the Mail Server service";

      openFirewall = mkEnableOption "Open default ports";

      mailDomain = mkOption {
        type = types.str;
        description = "The main domain used to reach the mail server";
      };

      domainPrefix = mkOption {
        type = types.str;
        description = "The prefix for the mail domain";
        default = "mail";
      };

      users = mkOption {
        type = with types;
          attrsOf (submodule ({name, ...}: {
            options = {
              passwordFile = mkOption {
                type = str;
                default = "/secrets/mail-server/${name}/passwordFile";
                description = "Path to the password file for this user";
              };

              sendOnly = mkEnableOption "Make this account send only";

              aliases = mkOption {
                type = listOf str;
                default = [];
                description = "Aliases for address";
              };

              sieve = {
                collect = mkOption {
                  type = attrsOf (listOf str);
                  default = {};
                  description = "Per user sieve options";
                };
              };
            };
          }));

        default = {};
        description = "List of mail accounts";
      };

      smtpRelay = {
        enable = mkEnableOption "Enable SMTP relay";

        domain = mkOption {
          type = types.str;
        };

        port = mkOption {
          type = types.ints.u16;
          default = 587;
        };

        secretsFile = mkOption {
          type = types.path;
        };
      };
    };
  };

  config = let
    inherit
      (lib)
      mkIf
      mapAttrs'
      mapAttrsToList
      concatStringsSep
      concatLines
      nameValuePair
      ;

    fqdn = "${cfg.domainPrefix}.${cfg.mailDomain}";
    caddyCertDir = "${config.services.caddy.dataDir}/.local/share/caddy/certificates/acme-v02.api.letsencrypt.org-directory";
  in
    mkIf cfg.enable {
      custom.services.restic.client.backups.mail-server = {
        location = "mail-server";
        files = [config.mailserver.storage.path];
      };

      services = {
        caddy.virtualHosts = {
          "https://${fqdn}" = {
            extraConfig = ''
              respond "Mail server is working!"
            '';
          };
        };
      };

      services = {
        postfix = mkIf cfg.smtpRelay.enable {
          mapFiles."sasl_passwd" = toString cfg.smtpRelay.secretsFile;

          settings.main = {
            relayhost = ["${cfg.smtpRelay.domain}:${toString cfg.smtpRelay.port}"];

            smtp_sasl_password_maps = "hash:/var/lib/postfix/conf/sasl_passwd";
            smtp_sasl_auth_enable = "yes";
            smtp_sasl_security_options = "noanonymous";
          };
        };
      };

      mailserver = {
        enable = true;
        stateVersion = 5;

        inherit (cfg) openFirewall;

        inherit fqdn;
        domains = [cfg.mailDomain];

        accounts =
          mapAttrs' (username: userOptions: let
            folderMoves = userOptions.sieve.collect;
          in
            nameValuePair "${username}@${cfg.mailDomain}" {
              inherit (userOptions) sendOnly aliases;

              sieveScript = mkIf (folderMoves != {}) ''
                require ["fileinto", "mailbox", "regex"];

                ${concatLines (mapAttrsToList (folderName: senders: ''
                    if header :regex "from" "${concatStringsSep "|" senders}" {
                      fileinto :create "${folderName}";
                      stop;
                    }
                  '')
                  folderMoves)}

                # This must be the last rule, it will check if list-id is set, and
                # file the message into the Lists folder for further investigation
                elsif header :matches "list-id" "<?*>" {
                  fileinto :create "Lists";
                  stop;
                }
              '';

              hashedPasswordFile = userOptions.passwordFile;
            })
          cfg.users;

        listeners = {
          imap.enable = false;
          imaps.enable = true;
          manageSieve.enable = true;
          submissions.enable = true;
          submission.enable = true;
        };

        virusScanning = true;
        dmarcReporting.enable = true;
        srs.enable = true;

        systemName = "Nixos Mailserver";
        systemDomain = cfg.mailDomain;

        x509 = {
          certificateFile = "${caddyCertDir}/${fqdn}/${fqdn}.crt";
          privateKeyFile = "${caddyCertDir}/${fqdn}/${fqdn}.key";
        };
      };
    };
}
