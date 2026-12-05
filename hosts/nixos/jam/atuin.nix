{
  services.atuin = {
    enable = true;
    host = "127.0.0.1";
    port = 8888;
    openRegistration = false;

    # Use jam's local PostgreSQL instance and its declarative atuin role/database.
    database.createLocally = true;
  };
}
