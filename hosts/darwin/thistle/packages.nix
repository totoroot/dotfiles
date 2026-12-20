{ pkgs, inputs, ... }:
let
  gdk = pkgs.google-cloud-sdk.withExtraComponents( with pkgs.google-cloud-sdk.components; [
    gke-gcloud-auth-plugin
  ]);
in
{
  modules.home.unfreePackages = {
    enable = true;
    packageNames = [
      # Explicitly allow the unfree GUI applications installed below.
      "android-studio"
      "tidal"
    ];
  };

  home.packages = with pkgs; [
    bitwarden-desktop
    black
    cheat
    curl
    exiftool
    findutils
    glow
    htop
    jq
    joshuto
    clolcat
    mpv
    nixpkgs-review
    podman-compose
    pdfcpu
    tree
    unar
    unzip
    wget
    yamllint
    shellcheck
    signal-desktop
    gdk
    geany
    go
    ydiff
    cachix
    niv
    gnused
    gnutar
    gnutls
    gawk
    maccy
    rectangle-pro
    itsycal
    karabiner-elements
    alt-tab-macos
    autoraise
    android-studio
    inkscape
    lunar
    prusa-slicer
    siyuan
    tidal
    xquartz
    python315
    python313Packages.virtualenv
    python313Packages.pip
    python313Packages.pip-tools
    python313Packages.pylint
    python313Packages.beautifulsoup4
    rapidraw
    gotop
    # orbstack
    inputs.rcat.packages.${pkgs.system}.default
    inputs.nixpkgs-handy.legacyPackages.${pkgs.system}.handy
  ];
}
