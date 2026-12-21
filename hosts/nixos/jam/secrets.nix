{ config, lib, ... }:

let
  secretsFile = builtins.path {
    path = ../../../secrets/jam.yaml;
    name = "jam-secrets";
  };
  windshiftSecretsFile = builtins.path {
    path = ../../../secrets/windshift.yaml;
    name = "windshift-secrets";
  };
  mkSecret = { key, path, owner ? "root", group ? "root", mode ? "0400", format ? "yaml" }: {
    sopsFile = secretsFile;
    inherit key path owner mode format;
  } // lib.optionalAttrs (group != null) { inherit group; };
in
{
  systemd.services = lib.mkIf config.modules.services.gramps-web.postgresql.enable (lib.genAttrs
    [ "podman-gramps-web" "podman-gramps-web-worker" ]
    (_: {
      requires = [ "sops-install-secrets.service" ];
      after = [ "sops-install-secrets.service" ];
    }));

  sops = {
    age.keyFile = "/var/lib/sops-nix/jam.txt";
    useSystemdActivation = true;
    secrets = {
      immich-smb-credentials = mkSecret {
        key = "IMMICH_SMB_CREDENTIALS";
        path = "/var/secrets/immich-smb.credentials";
      };
      immich-ml-schedule-api-key = mkSecret {
        key = "IMMICH_ML_SCHEDULE_API_KEY";
        path = "/var/secrets/immich-ml-schedule.api-key";
      };
      gramps-web-postgresql-env = lib.mkIf config.modules.services.gramps-web.postgresql.enable ((mkSecret {
        key = "GRAMPS_WEB_POSTGRESQL_ENV";
        path = "/var/secrets/gramps-web-postgresql.env";
      }) // {
        restartUnits = [ "podman-gramps-web.service" "podman-gramps-web-worker.service" ];
      });
      gramps-web-oidc-env = lib.mkIf config.jam.sso.grampsWeb.oidc.enable ((mkSecret {
        key = "GRAMPS_WEB_OIDC_ENV";
        path = "/var/secrets/gramps-web-oidc.env";
      }) // {
        restartUnits = [ "podman-gramps-web.service" ];
      });
      authelia-oidc-gramps-web-client-secret-hash = lib.mkIf config.jam.sso.grampsWeb.oidc.enable ((mkSecret {
        key = "AUTHELIA_OIDC_GRAMPS_WEB_CLIENT_SECRET_HASH";
        path = "/var/secrets/authelia/gramps_web_client_secret_hash";
        owner = "authelia";
        group = "authelia";
      }) // {
        restartUnits = [ "authelia-main.service" ];
      });
      restic-pantry-heartbeat-curl = mkSecret {
        key = "RESTIC_PANTRY_HEARTBEAT_CURL";
        path = "/var/secrets/restic-pantry-heartbeat.curl";
      };
      restic-pantry-ntfy-curl = mkSecret {
        key = "RESTIC_PANTRY_NTFY_CURL";
        path = "/var/secrets/restic-pantry-ntfy.curl";
      };
      ntfy-auth-env = (mkSecret {
        key = "NTFY_AUTH_ENV";
        path = "/var/secrets/ntfy-auth.env";
      }) // {
        restartUnits = [ "ntfy-sh.service" ];
      };
      restic-pantry-password = mkSecret {
        key = "RESTIC_PANTRY_PASSWORD";
        path = "/var/secrets/restic-pantry-password";
      };
      attic-client-env = mkSecret {
        key = "ATTICD_ENV";
        path = "/etc/atticd.env";
      };
      windshift-env = {
        sopsFile = windshiftSecretsFile;
        key = "WINDSHIFT_ENV";
        path = "/var/secrets/windshift.env";
        owner = "windshift";
        group = "windshift";
        mode = "0400";
        format = "yaml";
      };
      nextcloud-exporter-token = mkSecret {
        key = "NEXTCLOUD_EXPORTER_TOKEN";
        path = "/var/secrets/nextcloud-exporter.token";
        owner = "nextcloud-exporter";
        group = "nextcloud-exporter";
      };
      prometheus-home-assistant-api-token = mkSecret {
        key = "PROMETHEUS_HOME_ASSISTANT_API_TOKEN";
        path = "/var/secrets/prometheus-home-assistant-api.token";
        group = "prometheus";
        mode = "0440";
      };
      vaultwarden-database-url = mkSecret {
        key = "VAULTWARDEN_DATABASE_URL";
        path = "/var/secrets/vaultwarden-db.env";
        owner = "vaultwarden";
        group = "vaultwarden";
        mode = "0400";
      };
      gitlab-runner-default-token = mkSecret {
        key = "GITLAB_RUNNER_DEFAULT_TOKEN_ENV";
        path = "/var/secrets/gitlab-runner-default-token.env";
      };
      gitlab-runner-nix-token = mkSecret {
        key = "GITLAB_RUNNER_NIX_TOKEN_ENV";
        path = "/var/secrets/gitlab-runner-nix-token.env";
      };
      forgejo-runner-codeberg-token = mkSecret {
        key = "FORGEJO_RUNNER_CODEBERG_TOKEN";
        path = "/var/secrets/forgejo-runner-codeberg.token";
        mode = "0440";
      };
      authelia-jwt-secret = mkSecret {
        key = "AUTHELIA_JWT_SECRET";
        path = "/var/secrets/authelia/jwt_secret";
        owner = "authelia";
        group = "authelia";
        mode = "0400";
      };
      authelia-storage-encryption-key = mkSecret {
        key = "AUTHELIA_STORAGE_ENCRYPTION_KEY";
        path = "/var/secrets/authelia/storage_encryption_key";
        owner = "authelia";
        group = "authelia";
        mode = "0400";
      };
      authelia-session-secret = mkSecret {
        key = "AUTHELIA_SESSION_SECRET";
        path = "/var/secrets/authelia/session_secret";
        owner = "authelia";
        group = "authelia";
        mode = "0400";
      };
      authelia-oidc-hmac-secret = (mkSecret {
        key = "AUTHELIA_OIDC_HMAC_SECRET";
        path = "/var/secrets/authelia/oidc_hmac_secret";
        owner = "authelia";
        group = "authelia";
        mode = "0400";
      }) // {
        restartUnits = [ "authelia-main.service" ];
      };
      authelia-oidc-issuer-private-key = (mkSecret {
        key = "AUTHELIA_OIDC_ISSUER_PRIVATE_KEY";
        path = "/var/secrets/authelia/oidc_issuer_private_key";
        owner = "authelia";
        group = "authelia";
        mode = "0400";
      }) // {
        restartUnits = [ "authelia-main.service" ];
      };
      authelia-oidc-immich-client-secret-hash = (mkSecret {
        key = "AUTHELIA_OIDC_IMMICH_CLIENT_SECRET_HASH";
        path = "/var/secrets/authelia/immich_client_secret_hash";
        owner = "authelia";
        group = "authelia";
        mode = "0400";
      }) // {
        restartUnits = [ "authelia-main.service" ];
      };
      immich-oidc-client-secret = (mkSecret {
        key = "IMMICH_OIDC_CLIENT_SECRET";
        path = "/var/secrets/immich-oidc-client-secret";
      }) // {
        restartUnits = [ "immich-server.service" ];
      };
      authelia-oidc-grafana-client-secret-hash = lib.mkIf config.jam.sso.grafana.enable ((mkSecret {
        key = "AUTHELIA_OIDC_GRAFANA_CLIENT_SECRET_HASH";
        path = "/var/secrets/authelia/grafana_client_secret_hash";
        owner = "authelia";
        group = "authelia";
      }) // {
        restartUnits = [ "authelia-main.service" ];
      });
      grafana-oidc-client-secret = lib.mkIf config.jam.sso.grafana.enable ((mkSecret {
        key = "GRAFANA_OIDC_CLIENT_SECRET";
        path = "/var/secrets/grafana-oidc-client-secret";
        owner = "grafana";
        group = "grafana";
      }) // {
        restartUnits = [ "grafana.service" ];
      });
      acme-netcup-customer-number = mkSecret {
        key = "ACME_NETCUP_CUSTOMER_NUMBER";
        path = "/var/secrets/acme/netcup-customer-number";
      };
      acme-netcup-api-key = mkSecret {
        key = "ACME_NETCUP_API_KEY";
        path = "/var/secrets/acme/netcup-api-key";
      };
      acme-netcup-api-password = mkSecret {
        key = "ACME_NETCUP_API_PASSWORD";
        path = "/var/secrets/acme/netcup-api-password";
      };
      plausible-keybase = mkSecret {
        key = "PLAUSIBLE_SECRET_KEYBASE";
        path = "/var/secrets/plausible/keybase";
        mode = "0400";
      };
      rsvp-invite-code = mkSecret {
        key = "RSVP_INVITE_CODE";
        path = "/var/secrets/rsvp-invite-code";
      };
      mail-canary-password-hash = mkSecret {
        key = "MAIL_CANARY_PASSWORD_HASH";
        path = "/var/secrets/mailserver/mail-canary@thym.it";
        mode = "0400";
      };
      mailserver-admin-thym-it-password-hash = mkSecret {
        key = "MAILSERVER_ADMIN_THYM_IT_PASSWORD_HASH";
        path = "/var/secrets/mailserver/admin@thym.it";
        mode = "0400";
      };
      mailserver-praxis-grueneis-psychologie-at-password-hash = mkSecret {
        key = "MAILSERVER_PRAXIS_GRUENEIS_PSYCHOLOGIE_AT_PASSWORD_HASH";
        path = "/var/secrets/mailserver/praxis@grueneis-psychologie.at";
        mode = "0400";
      };
    };
  };
}
