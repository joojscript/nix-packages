{ pkgs, packages }:
let
  names = builtins.attrNames packages;
  checkMeta = name: package:
    assert package ? meta;
    assert package.meta ? description;
    assert package.meta ? homepage;
    pkgs.lib.nameValuePair name true;
in {
  metadata = pkgs.runCommand "package-metadata" { } ''
    touch $out
  '';
}
