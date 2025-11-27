{ config, lib, ... }:

{
  imports = [ ./module.nix ];

  options = {
    b = lib.mkOption {
      type = lib.types.int;
    };
  };

  config = {
    alloc.ports = {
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
        someOtherService = {
          start = 8;
          length = 6;
        };
      };
    };
    b = config.alloc.ports.blocks.someService.start;
  };
}
