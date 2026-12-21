{ config, lib, ... }:

let
  cfg = config.jam.sso.grafana;
  host = config.services.grafana.settings.server.domain;
  issuer = "https://login.thym.it";
  group = "grafana-users";
  scopes = [ "openid" "profile" "email" "groups" ];
  secret = config.sops.secrets.grafana-oidc-client-secret.path;
  digest = config.sops.secrets.authelia-oidc-grafana-client-secret-hash.path;
in
{
  options.jam.sso.grafana.enable = lib.mkEnableOption "Jam Grafana login through Authelia OIDC";

  config = lib.mkIf cfg.enable {
    services.authelia.instances.main.settings.identity_providers.oidc = {
      authorization_policies.grafana = {
        default_policy = "deny";
        rules = [ { policy = "two_factor"; subject = "group:${group}"; } ];
      };
      clients = [
        {
          client_id = "grafana";
          client_name = "Grafana";
          client_secret = "{{ secret \"${digest}\" }}";
          public = false;
          authorization_policy = "grafana";
          require_pkce = true;
          pkce_challenge_method = "S256";
          redirect_uris = [ "https://${host}/login/generic_oauth" ];
          inherit scopes;
          response_types = [ "code" ];
          grant_types = [ "authorization_code" ];
          token_endpoint_auth_method = "client_secret_basic";
        }
      ];
    };

    services.grafana.settings = {
      server = {
        http_addr = lib.mkForce "127.0.0.1";
        root_url = "https://${host}/";
      };
      "auth.anonymous".enabled = lib.mkForce false;
      "auth.generic_oauth" = {
        enabled = true;
        name = "Authelia";
        allow_sign_up = true;
        client_id = "grafana";
        client_secret = "$__file{${secret}}";
        scopes = lib.concatStringsSep " " scopes;
        auth_url = "${issuer}/api/oidc/authorization";
        token_url = "${issuer}/api/oidc/token";
        api_url = "${issuer}/api/oidc/userinfo";
        auth_style = "InHeader";
        use_pkce = true;
        login_attribute_path = "preferred_username";
        groups_attribute_path = "groups";
        allowed_groups = group;
        role_attribute_path = "contains(groups || `[]`, '${group}') && 'Viewer'";
        role_attribute_strict = true;
      };
    };

    services.nginx.virtualHosts.${host}.locations."/".proxyPass =
      lib.mkForce "http://127.0.0.1:${toString config.services.grafana.settings.server.http_port}";

    systemd.services.grafana = {
      requires = [ "sops-install-secrets.service" ];
      after = [ "sops-install-secrets.service" ];
    };
  };
}
