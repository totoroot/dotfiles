{ options, config, lib, ... }:

with lib;
with lib.my;
let
  cfg = config.modules.services.home-assistant;
  version = "2026.12.4";
  imageDigest = "sha256:5501371073e240d0577c82c5558e1020849de6b9d33547cdffd06983b68d5bdc";
in
{
  options.modules.services.home-assistant = {
    enable = mkBoolOpt false;
    port = mkOption {
      type = with types; int;
      default = 7901;
      description = "Port for Home Assistant web interface";
    };
  };

  config = mkIf cfg.enable {
    virtualisation.oci-containers.containers = {
      home-assistant = {
        image = "ghcr.io/home-assistant/home-assistant:${version}@${imageDigest}";
        volumes = [
          # "${home-assistant-config}:/config/configuration.yaml"
          "/var/lib/home-assistant:/config"
          "/etc/localtime:/etc/localtime:ro"
          "/run/dbus:/run/dbus:ro"
        ];
        extraOptions = [
          "--device=/dev/ttyUSB0"
          "--device=/dev/bus/usb"
          "--network=host"
          # Needed for Bluetooth to work
          "--cap-add=NET_ADMIN"
          "--cap-add=NET_RAW"
        ];
        autoStart = true;
      };
    };

    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ cfg.port ];

    # Never got the ZigBee Home Automation Integration to work with the Home Assistant module

    #     services = {
    #       home-assistant = {
    #         enable = true;
    #         package =
    #           (pkgs.home-assistant.override {
    #             extraPackages = ps: [
    #               # Needed for PostgreSQL backend
    #               ps.psycopg2
    #             ];
    #           });
    #         config = {
    #           default_config = {};
    #           http = {
    #             server_port = port;
    #             trusted_proxies = [
    #               "127.0.0.1"
    #               "::1"
    #               "100.64.0.1"
    #               "fd7a:115c:a1e0::5"
    #             ];
    #             use_x_forwarded_for = true;
    #           };
    #           recorder.db_url = "postgresql://@/hass";
    #           homeassistant = {
    #             name = "Home";
    #             unit_system = "metric";
    #             time_zone = config.time.timeZone;
    #             temperature_unit = "C";
    #             # Set in $DOTFILES/hosts/personal.nix
    #             longitude = config.location.longitude;
    #             latitude = config.location.latitude;
    #           };
    #           frontend = { };
    #           history = { };
    #           logbook = { };
    #           map = { };
    #           tts = [ { platform = "google_translate"; } ];
    #           zha = {
    #             database_path = "/var/lib/hass/zigbee.db";
    #             enable_quirks = false;
    #           };
    #           logger = {
    #             default = "info";
    #             logs = {
    #               "homeassistant.core" = "debug";
    #               "homeassistant.components.zha" = "debug";
    #               "bellows.zigbee.application" = "debug";
    #               "bellows.ezsp" = "debug";
    #               "zigpy" = "debug";
    #               "zigpy_cc" = "debug";
    #               "zigpy_deconz.zigbee.application" = "debug";
    #               "zigpy_deconz.api" = "debug";
    #               "zigpy_xbee.zigbee.application" = "debug";
    #               "zigpy_xbee.api" = "debug";
    #               "zigpy_zigate" = "debug";
    #               "zhaquirks" = "debug";
    #             };
    #           };
    #         };
    #
    #         configDir = "/var/lib/home-assistant";
    #         configWritable = true;
    #         openFirewall = true;
    #         extraComponents = [
    #           "default_config"
    #           "zha"
    #           "esphome"
    #           "met"
    #           "radio_browser"
    #           "homeassistant"
    #         ];
    #       };
    #
    #       postgresql = {
    #         ensureDatabases = [ "hass" ];
    #         ensureUsers = [{
    #           name = "hass";
    #           ensureDBOwnership = true;
    #         }];
    #       };
    #     };
    #
    #     environment.systemPackages = [ config.services.home-assistant.package ];
  };
}
