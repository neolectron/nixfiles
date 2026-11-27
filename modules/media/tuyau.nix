{ inputs, ... }:
{
  # Declarative PipeWire patchbay: GPU graph editor plus `tuyau` CLI.
  flake.modules.homeManager.tuyau =
    { ... }:
    {
      imports = [ inputs.tuyau.homeManagerModules.default ];
      programs.tuyau.enable = true;
    };
}
