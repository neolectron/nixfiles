{ ... }:
{
  # HDMI-A-1 goes through the NanoKVM Pro (HDMI passthrough to the Acer).
  # amdgpu's "Broadcast RGB" is Automatic, which sends TV range (16-235) for
  # 1920x1080@60, a CEA video mode. The Acer reads the AVI infoframe and
  # expands it, but the KVM's capture chip (LT6911UXC) ignores it, so the
  # KVM shows a grey, washed-out picture. Force full range (0-255).
  #
  # niri has no setting for it, and only the DRM master may change it, so
  # it is set before greetd starts niri. niri's atomic commits keep
  # properties it does not manage, so the value should last the session.
  flake.modules.nixos.frostbit-hdmi-full-rgb =
    { pkgs, ... }:
    {
      systemd.services.hdmi-full-rgb = {
        description = "Send full-range RGB on HDMI-A-1 (NanoKVM capture)";
        wantedBy = [ "display-manager.service" ];
        before = [ "display-manager.service" ];
        after = [ "systemd-modules-load.service" ];
        path = [
          pkgs.libdrm
          pkgs.gawk
          pkgs.coreutils
          pkgs.systemd
        ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          # A switch starts new units at once, but niri then owns the display.
          if systemctl is-active --quiet display-manager.service; then
            echo "display manager running: Broadcast RGB applies at next boot"
            exit 0
          fi
          connector=""
          for _ in $(seq 50); do
            connector="$(modetest -M amdgpu -c 2>/dev/null | awk '$4 == "HDMI-A-1" { print $1; exit }')"
            [ -n "$connector" ] && break
            sleep 0.2
          done
          if [ -z "$connector" ]; then
            echo "HDMI-A-1 not found on amdgpu" >&2
            exit 1
          fi
          # Broadcast RGB: Automatic=0, Full=1, Limited 16:235=2.
          modetest -M amdgpu -w "$connector:Broadcast RGB:1"
          echo "HDMI-A-1 (connector $connector): Broadcast RGB = Full"
        '';
      };
    };
}
