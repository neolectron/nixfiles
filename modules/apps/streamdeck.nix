{ inputs, ... }:
{
  # Package, user service and docs live in github:neolectron/systemcontrol.
  flake.modules.homeManager.streamdeck = inputs.systemcontrol.homeManagerModules.default;
}
