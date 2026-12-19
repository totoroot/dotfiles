{ ... }:
{
  imports = [
    ../../../home/bridge.nix
  ];

  home.file = {
    "dev/.use".text = "development";
    "dls/.use".text = "downloads";
    "nts/.use".text = "notes";
    "tmp/.use".text = "temporary files";
  };
}
