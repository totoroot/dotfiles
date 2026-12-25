{ config, lib, ... }:

let
  cfg = config.jam.sso.grampsWeb;
  host = "ahnen.xn--berwachungsbehr-mtb1g.de";
  issuer = "https://login.thym.it";
  group = "family";
  scopes = [ "openid" "profile" "email" ];
  digest = config.sops.secrets.authelia-oidc-gramps-web-client-secret-hash.path;
  envFile = config.sops.secrets.gramps-web-oidc-env.path;
  protectedProxy = {
    proxyPass = "http://127.0.0.1:${toString config.modules.services.gramps-web.port}";
    recommendedProxySettings = true;
    extraConfig = ''
      auth_request /_authelia;
      auth_request_set $gramps_login $upstream_http_location;
      error_page 401 =302 $gramps_login;
    '';
  };
  oidcConfig = lib.mkIf cfg.oidc.enable {
    virtualisation.oci-containers.containers.gramps-web = {
      environment = {
        GRAMPSWEB_OIDC_ENABLED = "true";
        GRAMPSWEB_OIDC_ISSUER = issuer;
        GRAMPSWEB_OIDC_NAME = "Authelia";
        GRAMPSWEB_OIDC_CLIENT_ID = "gramps";
        GRAMPSWEB_OIDC_SCOPES = lib.concatStringsSep " " scopes;
        GRAMPSWEB_OIDC_PKCE = "true";
      };
      environmentFiles = [ envFile ];
    };

    systemd.services.podman-gramps-web = {
      requires = [ "sops-install-secrets.service" ];
      after = [ "sops-install-secrets.service" ];
    };

    services.authelia.instances.main.settings.identity_providers.oidc = {
      authorization_policies.gramps = {
        default_policy = "deny";
        rules = [ { policy = "one_factor"; subject = "group:${group}"; } ];
      };
      clients = [
        {
          client_id = "gramps";
          client_name = "Gramps Web";
          client_secret = "{{ secret \"${digest}\" }}";
          public = false;
          authorization_policy = "gramps";
          require_pkce = true;
          pkce_challenge_method = "S256";
          # Gramps Web API 3.26 uses the provider in the path, not the query.
          redirect_uris = [ "https://${host}/api/oidc/callback/custom" ];
          inherit scopes;
          response_types = [ "code" ];
          grant_types = [ "authorization_code" ];
          token_endpoint_auth_method = "client_secret_basic";
          consent_mode = "pre-configured";
          pre_configured_consent_duration = "365 days";
        }
      ];
    };
  };
in
{
  options.jam.sso.grampsWeb = {
    enable = lib.mkEnableOption "Jam Gramps Web HTTPS route protected by Authelia";
    oidc.enable = lib.mkEnableOption "Gramps Web native OIDC login through Authelia";
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      assertions = [
        {
          assertion = config.modules.services.gramps-web.enable
            && config.services.authelia.instances.main.enable
            && config.services.nginx.enable;
          message = "Jam Gramps Web SSO requires Gramps Web, Authelia and Nginx.";
        }
      ];

      modules.services.gramps-web.baseUrl = "https://${host}";

      services.authelia.instances.main.settings.access_control.rules = lib.mkBefore [
        { domain = host; policy = "one_factor"; subject = "group:${group}"; }
        { domain = host; policy = "deny"; }
      ];

      services.nginx.virtualHosts.${host} = {
        enableACME = true;
        forceSSL = true;
        extraConfig = "client_max_body_size 100m;";
        locations = {
          "/" = protectedProxy;
          "^~ /api/oidc/" = protectedProxy // {
            # Don't put callback codes or account-link tickets in access logs.
            extraConfig = protectedProxy.extraConfig + "access_log off;";
          };
          "= /_authelia".extraConfig = ''
            internal;
            proxy_pass http://127.0.0.1:${toString config.modules.services.authelia.port}/api/authz/auth-request;
            proxy_set_header X-Original-URL $scheme://${host}$request_uri;
            proxy_set_header X-Original-Method $request_method;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Forwarded-Host $host;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Server $hostname;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header Host $proxy_host;
            proxy_set_header Content-Length "";
            proxy_pass_request_body off;
            # Use the portal cookie at the gate. Gramps still gets its own API token.
            proxy_set_header Authorization "";
            proxy_set_header Proxy-Authorization "";
          '';
        };
      };
    }
    oidcConfig
  ]);
}
