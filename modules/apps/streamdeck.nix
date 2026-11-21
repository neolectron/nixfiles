{ inputs, ... }:
{
  # Package, user service and docs live in github:neolectron/streamdeck.
  flake.modules.homeManager.streamdeck = inputs.streamdeck.homeManagerModules.default;
}
