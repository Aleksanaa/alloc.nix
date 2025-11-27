{
  lib ? import <nixpkgs/lib>,
}:

/**
  Input a starting point, an interval length, and a series of
  blocks containing static blocks with fixed starting positions
  and interval lengths, and dynamic blocks with only interval
  lengths. Use First Fit algorithm to assign intervals to the
  dynamic blocks and output the final result.

  # Inputs

  `start`
  : The starting position of the allocation (inclusive)

  `interval`
  : The total length of the allocated interval

  `initBlocks`
  : A set of initial blocks with { start, length } or only { length }

  # Type
  ```
  alloc :: int -> int -> set -> set
  ```

  # Examples
  :::{.example}
  ## `alloc` usage example

  ```
  alloc 1000 100 {
    a = { start = 1001; length = 2; };
    b = { length = 9; };
    c = { start = 1007; length = 2; };
    d = { length = 1; };
  }
  => {
    a = { start = 1001; length = 2; };
    b = { start = 1009; length = 9; };
    c = { start = 1007; length = 2; };
    d = { start = 1003; length = 1; };
  }
  ```
*/
start: interval: initBlocks:

let
  all = lib.mapAttrsToList (n: v: v // { name = n; }) initBlocks;
  static = lib.sort (a: b: a.start < b.start) (lib.filter (x: x ? start) all);
  dynamic = lib.filter (x: !(x ? start)) all;

  end = start + interval;

  scanStatic =
    lib.foldl'
      (
        acc: b:
        if b.length <= 0 then
          throw "Illegal input: Block '${b.name}' doesn't have a positive length: ${toString b.length}"
        else if b.start < start then
          throw "Out of bounds: Block '${b.name}' starts at ${toString b.start}, exceeding the allocation start ${toString start}"
        else if b.start < acc.cursor then
          throw "Overlap detected: Block '${b.name}' starts at ${toString b.start}, but previous memory usage ends at ${toString acc.cursor}."
        else if (b.start + b.length) > end then
          throw "Out of bounds: Block '${b.name}' ends at ${toString (b.start + b.length)}, exceeding limit ${toString end}."
        else
          {
            cursor = b.start + b.length;
            gaps =
              acc.gaps
              ++ lib.optional (b.start > acc.cursor) {
                start = acc.cursor;
                length = b.start - acc.cursor;
              };
          }
      )
      {
        cursor = start;
        gaps = [ ];
      }
      static;

  allGaps =
    scanStatic.gaps
    ++ lib.optional (scanStatic.cursor < end) {
      start = scanStatic.cursor;
      length = end - scanStatic.cursor;
    };

  allocateOne =
    gaps: len:
    if gaps == [ ] then
      null
    else
      let
        g = lib.head gaps;
        rest = lib.tail gaps;
      in
      if g.length >= len then
        {
          start = g.start;
          gaps =
            lib.optional (g.length > len) {
              start = g.start + len;
              length = g.length - len;
            }
            ++ rest;
        }
      else
        let
          res = allocateOne rest len;
        in
        if res == null then null else res // { gaps = [ g ] ++ res.gaps; };

  finalBlocks =
    lib.foldl'
      (
        acc: b:
        let
          res = allocateOne acc.gaps b.length;
        in
        if res == null then
          throw "Out of memory: Not enough contiguous space for dynamic block '${b.name}' with length ${toString b.length}."
        else
          {
            gaps = res.gaps;
            out = acc.out ++ [ (b // { start = res.start; }) ];
          }
      )
      {
        gaps = allGaps;
        # Make sure scanStatic is checked, to benefit static only usage
        out = lib.seq scanStatic.cursor static;
      }
      dynamic;
in
lib.listToAttrs (
  map (x: {
    name = x.name;
    value = removeAttrs x [ "name" ];
  }) finalBlocks.out
)
