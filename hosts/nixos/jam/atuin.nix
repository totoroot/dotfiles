{
  services.atuin = {
    enable = true;
    host = "127.0.0.1";
    port = 8889;
    openRegistration = false;

    # The upstream module enables PostgreSQL provisioning too. Keep this explicit
    # in jam's service config so the role and database are unambiguous here.
    database.createLocally = true;
  };

  services.postgresql = {
    ensureDatabases = [ "atuin" ];
    ensureUsers = [
      {
        name = "atuin";
        ensureDBOwnership = true;
      }
    ];
  };
}
