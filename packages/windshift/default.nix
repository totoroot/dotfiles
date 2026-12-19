{ lib
, fetchgit
, fetchurl
, buildGo127Module
, go_1_27
, buildNpmPackage
, nodejs_26
, git
}:

let
  go_1_27_5 = go_1_27.overrideAttrs (old: rec {
    version = "1.27.5";
    src = fetchurl {
      url = "https://go.dev/dl/go${version}.src.tar.gz";
      hash = "sha256-cri6xmlmaxpycG8HA7q/iTbzFhg6/UzcR5rbKlmzR3k=";
    };
  });

  # The locked nixpkgs revision has Go 1.27.4, but this release requires 1.27.5.
  # Build a matching toolchain until the package set catches up.
  useGo1275 = ''export PATH=${go_1_27_5}/bin:$PATH'';

  pname = "windshift";
  version = "1.0.0-rc3";
  rev = "c50fbd92ea1bbf95ae4cc1372b679de1a59aa96c";

  src = fetchgit {
    url = "https://github.com/Windshiftapp/windshift.git";
    inherit rev;
    hash = "sha256-cAvFhs8ILG1BLsSOKvydOhOaOGp1rd3uDyKl0YaBnDo=";
  };

  frontend = buildNpmPackage {
    pname = "${pname}-frontend";
    inherit version src;

    sourceRoot = "${src.name}/frontend";
    nodejs = nodejs_26;
    npmDepsFetcherVersion = 2;
    npmDepsHash = "sha256-okLXUe60B71bvb5R8CdsLPFUvOtj48G2X0qSGPeJ2wk=";

    # Upstream pins exact Node/npm patch releases; nixpkgs patch differences
    # are acceptable for this frontend build.
    npmFlags = [ "--ignore-scripts" "--no-audit" "--no-fund" "--engine-strict=false" ];

    buildPhase = ''
      runHook preBuild
      npm run build
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r dist $out/
      runHook postInstall
    '';

    meta.platforms = lib.platforms.all;
  };
in
buildGo127Module {
  inherit pname version src;

  vendorHash = "sha256-/LUZ7kKT8DIdDmgHaZsm+7d9l5w6an/mUKm8EwNFS+Y=";
  subPackages = [ "." ];

  nativeBuildInputs = [ git ];
  preConfigure = useGo1275;
  overrideModAttrs = _finalAttrs: previousAttrs: {
    preConfigure = (previousAttrs.preConfigure or "") + "\n" + useGo1275;
  };

  env.CGO_ENABLED = 0;
  env.GOTOOLCHAIN = "local";

  preBuild = ''
    rm -rf frontend/dist
    mkdir -p frontend
    cp -r ${frontend}/dist frontend/dist
  '';

  ldflags = [
    "-s"
    "-w"
    "-X" "windshift/internal/version.Version=${version}"
    "-X" "windshift/internal/version.Commit=${rev}"
    "-X" "windshift/internal/version.Date=unknown"
    "-X" "windshift/internal/version.ReleaseName="
  ];

  meta = with lib; {
    description = "Self-hosted work management platform for teams";
    homepage = "https://github.com/Windshiftapp/core";
    license = licenses.agpl3Only;
    platforms = platforms.unix;
    mainProgram = "windshift";
  };
}
