# PlatformIO pins Marshmallow 3, which requires flit-core < 4 to build.
_final: prev:
{
  platformio-core = prev.lib.makeOverridable ({ python3 ? prev.python3, ... }@args:
    prev.platformio-core.override (args // {
      python3 = python3 // {
        override = pythonArgs: python3.override (pythonArgs // {
          packageOverrides = self: super:
            let
              overrides = (pythonArgs.packageOverrides or (_: _: { })) self super;
            in
            overrides // prev.lib.optionalAttrs (overrides ? marshmallow) {
              marshmallow = overrides.marshmallow.overridePythonAttrs (old:
                prev.lib.optionalAttrs (old.version == "3.26.1") {
                  build-system = [ self.flit-core_3 ];
                });
            };
        });
      };
    })) { };
}
