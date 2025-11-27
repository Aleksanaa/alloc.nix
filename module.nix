{
  lib,
  ...
}:

let
  alloc = lib.alloc or (import ./default.nix { inherit lib; });

  allocBlock = lib.types.submodule {
    options = {
      start = lib.mkOption {
        description = ''
          The starting position of block, inclusive.
          Leave null for dynamic blocks.
        '';
        type = lib.types.nullOr lib.types.int;
        default = null;
      };
      length = lib.mkOption {
        description = "The length of the block.";
        type = lib.types.ints.positive;
        default = 1;
      };
    };
  };
  allocInterval = lib.types.submodule {
    options = {
      start = lib.mkOption {
        description = "The starting position of the interval to allocate, inclusive.";
        type = lib.types.int;
        default = 1;
      };
      interval = lib.mkOption {
        description = "The length of the interval.";
        type = lib.types.ints.positive;
      };
      blocks = lib.mkOption {
        description = "An attribute set of blocks.";
        type = lib.types.attrsOf allocBlock;
        apply = lib.mapAttrs (n: v: if v.start == null then { inherit (v) length; } else v);
      };
    };
  };
in
{
  options.alloc = lib.mkOption {
    type = lib.types.attrsOf allocInterval;
    description = "An attribute set of all intervals to allocate.";
    default = { };
    example = {
      ports = {
        start = 1;
        interval = 65535;
        blocks = {
          someService = {
            length = 10;
          };
          anotherService = {
            start = 1714;
            length = 50;
          };
        };
      };
    };
    apply = lib.mapAttrs (n: v: v // { blocks = alloc v.start v.interval v.blocks; });
  };
}
