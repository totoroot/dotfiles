{ config, lib, ... }:

let
  usersFile = "/var/lib/authelia-main/users_database.yml";
  restrictImmich = config.jam.sso.immichGroupPolicy;
in
{
  imports = [
    { options.jam.sso.immichGroupPolicy = lib.mkEnableOption "restrict Immich OIDC to the Authelia immich-users group"; }
  ];

  modules.services.authelia.usersDatabaseFile = usersFile;

  services.authelia.instances.main = {
    secrets = {
      oidcHmacSecretFile = config.sops.secrets.authelia-oidc-hmac-secret.path;
      oidcIssuerPrivateKeyFile = config.sops.secrets.authelia-oidc-issuer-private-key.path;
    };
    settings.identity_providers.oidc.authorization_policies.immich = lib.mkIf restrictImmich {
      default_policy = "deny";
      rules = [ { policy = "two_factor"; subject = "group:immich-users"; } ];
    };
    settings.identity_providers.oidc.clients = [
      {
        client_id = "immich";
        client_name = "Immich";
        client_secret = "{{ secret \"${config.sops.secrets.authelia-oidc-immich-client-secret-hash.path}\" }}";
        public = false;
        authorization_policy = if restrictImmich then "immich" else "two_factor";
        consent_mode = "pre-configured";
        pre_configured_consent_duration = "365 days";
        require_pkce = true;
        pkce_challenge_method = "S256";
        redirect_uris = [
          "https://photos.thym.it/auth/login"
          "https://photos.thym.it/user-settings"
          "app.immich:///oauth-callback"
        ];
        scopes = [ "openid" "profile" "email" ];
        response_types = [ "code" ];
        grant_types = [ "authorization_code" ];
        access_token_signed_response_alg = "none";
        userinfo_signed_response_alg = "none";
        token_endpoint_auth_method = "client_secret_basic";
      }
    ];
  };

  services.authelia.instances.main.settings.notifier = lib.mkForce {
    smtp = {
      address = "smtp://127.0.0.1:25";
      sender = "Authelia <admin@thym.it>";
      identifier = config.mailserver.fqdn;
      startup_check_address = "admin@thym.it";
      # Only the unauthenticated loopback hop to Jam's own Postfix is plaintext.
      disable_require_tls = true;
      disable_starttls = true;
    };
  };

  systemd.services.authelia-main = {
    wants = [ "postfix.service" ];
    requires = [ "sops-install-secrets.service" ];
    after = [ "postfix.service" "sops-install-secrets.service" ];
  };

  services.restic.backups.pantry.paths = [ usersFile ];
}
