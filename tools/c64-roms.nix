{ pkgs }:

# The file names expected by retro-archaeology-skills (C64_ROM_DIR).
pkgs.linkFarm "c64-roms" [
  {
    name = "basic.bin";
    path = "${pkgs.vice}/share/vice/C64/basic-901226-01.bin";
  }
  {
    name = "kernal.bin";
    path = "${pkgs.vice}/share/vice/C64/kernal-901227-03.bin";
  }
  {
    name = "chargen.bin";
    path = "${pkgs.vice}/share/vice/C64/chargen-901225-01.bin";
  }
  {
    name = "dos1541.bin";
    path = "${pkgs.vice}/share/vice/DRIVES/dos1541-325302-01+901229-05.bin";
  }
]
