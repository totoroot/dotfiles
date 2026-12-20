{ config, ... }:

{
  # Stage the directory independently of Authelia. No public listener or proxy.
  services.lldap = {
    enable = true;
    database.type = "postgresql"; # Included in Jam's existing backup-all dump.
    environmentFile = config.sops.secrets.lldap-key-seed-env.path;
    silenceForceUserPassResetWarning = true; # The SOPS password is bootstrap-only.
    environment = {
      LLDAP_LDAP_USER_PASS_FILE = "%d/admin-password";
      LLDAP_JWT_SECRET_FILE = "%d/jwt-secret";
    };
    settings = {
      ldap_host = "127.0.0.1";
      http_host = "127.0.0.1";
      ldap_base_dn = "dc=thym,dc=it";
      ldap_user_email = "admin@thym.it";
      key_file = ""; # Derive the server key from the stable SOPS seed.
      force_ldap_user_pass_reset = false;
    };
  };

  systemd.services.lldap = {
    requires = [ "sops-install-secrets.service" "postgresql-setup.service" ];
    after = [ "sops-install-secrets.service" "postgresql-setup.service" ];
    serviceConfig = {
      LoadCredential = [
        "admin-password:${config.sops.secrets.lldap-admin-password.path}"
        "jwt-secret:${config.sops.secrets.lldap-jwt-secret.path}"
      ];
    };
  };
}
