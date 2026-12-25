# The source tree is the gitlint-core distribution, not gitlint.
final: prev:
{
  gitlint = prev.gitlint.overrideAttrs (old: {
    pname = "gitlint-core";
    name = "gitlint-core-${old.version}";
  });
}
