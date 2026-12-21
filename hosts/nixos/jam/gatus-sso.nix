{ config, lib, ... }:

{
  options.jam.sso.gatusGroupPolicy = lib.mkEnableOption "restrict the Gatus vhost to the Authelia gatus-users group";

  config = lib.mkIf config.jam.sso.gatusGroupPolicy {
    services.authelia.instances.main.settings.access_control.rules = lib.mkBefore [
      {
        domain = config.modules.services.gatus.hostName;
        subject = "group:gatus-users";
        policy = "two_factor";
      }
      {
        domain = config.modules.services.gatus.hostName;
        policy = "deny";
      }
    ];
  };
}
