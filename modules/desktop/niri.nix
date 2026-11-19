{ inputs, config, ... }:
let
  username = config.nixfiles.username;
in
{
  # NixOS side: enable niri compositor + greetd auto-login
  flake.modules.nixos.niri =
    { pkgs, lib, ... }:
    let
      portalConfig = {
        default = [
          "gnome"
          "gtk"
        ];
        # Use KDE's file chooser so portal-aware apps integrate with Dolphin.
        "org.freedesktop.impl.portal.FileChooser" = [ "kde" ];
        "org.freedesktop.impl.portal.OpenURI" = [
          "kde"
          "gtk"
        ];
        # The "Open With" dialog OpenURI shows. KDE's has search, all installed
        # apps and "Choose Other…"; GNOME's lists only registered handlers.
        "org.freedesktop.impl.portal.AppChooser" = [ "kde" ];
        "org.freedesktop.impl.portal.Access" = [ "gtk" ];
        "org.freedesktop.impl.portal.Notification" = [
          "kde"
          "gtk"
        ];
        "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
        "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
        "org.freedesktop.impl.portal.Screenshot" = [ "gnome" ];
      };
    in
    {
      imports = [
        inputs.niri.nixosModules.niri
      ];

      programs.niri.enable = true;
      programs.niri.package = pkgs.niri;

      xdg.portal.extraPortals = [
        pkgs.xdg-desktop-portal-gtk
        pkgs.kdePackages.xdg-desktop-portal-kde
      ];

      xdg.portal.config = {
        niri = portalConfig;
        gnome = portalConfig;
      };

      systemd.user.services.xdg-desktop-portal.serviceConfig.Environment = "XDG_CURRENT_DESKTOP=gnome";

      # The KDE portal dialogs (Open With, file chooser) and KDE apps read their
      # style, icons and colors from Plasma's settings; without this they fall
      # back to unstyled Qt.
      qt.enable = true;
      qt.platformTheme = lib.mkDefault "kde";
      qt.style = lib.mkDefault "breeze";

      # Electron apps on Wayland
      environment.sessionVariables.NIXOS_OZONE_WL = "1";

      # greetd: auto-login into niri
      services.greetd = {
        enable = true;
        settings = {
          default_session = {
            command = "niri-session";
            user = username;
          };
        };
      };

      # Restart greetd after logout so it re-triggers auto-login into niri
      services.greetd.restart = true;
    };

  # Home Manager side: niri keybindings, layout, and startup
  flake.modules.homeManager.niri =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      nixDefaultApplications =
        pkgs.runCommand "default-applications-mimeapps.list" { } ''
          ${pkgs.gawk}/bin/awk '/^\[/ { keep = ($0 == "[Default Applications]") } keep' \
            ${config.xdg.configFile."mimeapps.list".source} > $out
        '';

      # Chrome can set an extension popup's title after it opens, too late for
      # an open-floating window rule to match it.
      floatBitwardenPopups = pkgs.writeShellApplication {
        name = "niri-float-bitwarden-popups";
        runtimeInputs = [
          pkgs.niri
          pkgs.jq
        ];
        text = ''
          niri msg -j event-stream | jq --unbuffered -r '
            if .WindowsChanged then
              .WindowsChanged.windows[]
            elif .WindowOpenedOrChanged then
              .WindowOpenedOrChanged.window
            else
              empty
            end
            | select(
                .title == "Bitwarden"
                and (.app_id == "google-chrome" or ((.app_id // "") | startswith("chrome-")))
                and (.is_floating | not)
              )
            | .id
          ' | while IFS= read -r id; do
            if ! niri msg action move-window-to-floating --id "$id"; then
              echo "Could not float Bitwarden popup window $id" >&2
            fi
          done
        '';
      };
    in
    {
      # Cursor theme (must match niri cursor settings so compositor and apps agree)
      home.pointerCursor = {
        enable = true;
        name = lib.mkDefault "Adwaita";
        package = lib.mkDefault pkgs.adwaita-icon-theme;
        size = lib.mkDefault 24;
        gtk.enable = true;
      };

      # Let HM manage GTK settings so cursor theme propagates to GTK apps
      gtk.enable = true;
      gtk.gtk4.theme = null;

      # Nix-declared handlers (xdg.mimeApps) win; choices made in the "Open
      # With" dialog are the fallback. Lookups read <desktop>-mimeapps.list
      # before mimeapps.list, so Nix owns the desktop-specific files and leaves
      # ~/.config/mimeapps.list writable for the dialog. "gnome" is the desktop
      # name the portal runs under (see the NixOS half).
      # Desktop-specific files may only hold [Default Applications]; Home
      # Manager's ~/.local/share/applications/mimeapps.list keeps the added and
      # removed associations.
      xdg.configFile."mimeapps.list".enable = false;
      xdg.configFile."niri-mimeapps.list".source = nixDefaultApplications;
      xdg.configFile."gnome-mimeapps.list".source = nixDefaultApplications;

      # Dark Breeze colors for Qt/KDE windows, matching the GTK prefer-dark
      # setting. kdeglobals stays writable because KDE apps store state in it.
      home.activation.kdeColorScheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if ! grep -qx 'ColorScheme=BreezeDark' "$HOME/.config/kdeglobals" 2>/dev/null; then
          run ${pkgs.kdePackages.plasma-workspace}/bin/plasma-apply-colorscheme BreezeDark
        fi
      '';

      # Apps such as Wine and Chrome write ~/.local/share/applications/mimeinfo.cache.
      # GIO, and so the OpenURI portal, trusts it over the .desktop files, so
      # a handler Home Manager adds later (e.g. paper://) shows "No Apps
      # Available". Rebuild it after every activation.
      home.activation.updateUserDesktopDatabase = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        if [ -d "$HOME/.local/share/applications" ]; then
          run ${pkgs.desktop-file-utils}/bin/update-desktop-database "$HOME/.local/share/applications"
        fi
      '';

      programs.niri.settings = {
        # Window rules
        window-rules = [
          # Slight corner radius on all windows
          {
            geometry-corner-radius =
              let
                r = 2.0;
              in
              {
                top-left = r;
                top-right = r;
                bottom-left = r;
                bottom-right = r;
              };
            clip-to-geometry = true;
          }

          # KDE portal dialogs (Open With, file chooser)
          {
            matches = [
              { app-id = "^org\\.freedesktop\\.impl\\.portal\\.desktop\\.kde$"; }
            ];
            open-floating = true;
            default-column-width.fixed = 760;
            default-window-height.fixed = 560;
          }

          # Chrome / Chromium Picture-in-Picture
          {
            matches = [
              { title = "^Picture in picture$"; }
            ];
            open-floating = true;
          }

          # fix steam popups holy fuck they're annoying
          {
            matches = [
              { app-id = "^steam$"; }
            ];
            excludes = [
              { title = "^Steam$"; }
            ];
            open-floating = true;
            open-focused = false;
            default-floating-position = {
              relative-to = "bottom-right";
              x = 16;
              y = 16;
            };
          }

          # Steam Big Picture (also opened by Steam Link / Remote Play) is a full-screen UI,
          # not a popup: undo the rule above for it.
          {
            matches = [
              {
                app-id = "^steam$";
                title = "^Steam Big Picture Mode$";
              }
            ];
            open-floating = false;
            open-fullscreen = true;
            open-focused = true;
          }

          # Wine popups/menus/scrollbars — float everything except the main window
          # Wine apps create separate windows for menus, scrollbars, etc.
          # Main windows have a real title; popups have "" or "menu".
          {
            matches = [
              { app-id = "\\.exe$"; }
            ];
            excludes = [
              {
                app-id = "\\.exe$";
                title = ".+";
              }
            ];
            open-floating = true;
          }
          {
            matches = [
              {
                app-id = "\\.exe$";
                title = "^menu$";
              }
            ];
            open-floating = true;
          }

          # pwvucontrol — floating top-right
          {
            matches = [
              { app-id = "^com\\.saivert\\.pwvucontrol$"; }
            ];
            open-floating = true;
            default-floating-position = {
              x = 0;
              y = 0;
              relative-to = "top-right";
            };
          }

          # WiFi Audio Streaming has a narrow utility window; keep it close to
          # the tray instead of stretching it into a tiled column.
          {
            matches = [
              {
                app-id = "^MainKt$";
                title = "^WiFi Audio Streaming$";
              }
            ];
            open-floating = true;
            default-floating-position = {
              x = 16;
              y = 16;
              relative-to = "top-right";
            };
          }

          # Ghostty glassy blur effect - niri 26.04+
        ];

        # Show Noctalia's wallpaper backdrop in the overview.
        layer-rules = [
          {
            matches = [ { namespace = "^noctalia-backdrop"; } ];
            place-within-backdrop = true;
          }
        ];

        # Cursor theme (must match home.pointerCursor so niri and spawned apps agree)
        cursor = {
          theme = lib.mkDefault "Adwaita";
          size = lib.mkDefault 24;
        };

        # XWayland support via xwayland-satellite (X11 compat for apps like Discord)
        xwayland-satellite.path = lib.getExe pkgs.xwayland-satellite;

        # Spawn Noctalia and other startup apps
        spawn-at-startup = [
          { command = [ "noctalia" ]; }
          { command = [ (lib.getExe floatBitwardenPopups) ]; }
        ];

        # Environment
        environment = {
          "NIXOS_OZONE_WL" = "1";
        };

        # Input
        input = {
          keyboard.xkb = {
            layout = lib.mkDefault "us";
          };
          mouse = {
            accel-speed = lib.mkDefault 0.6;
            accel-profile = lib.mkDefault "flat";
          };
          focus-follows-mouse.enable = lib.mkDefault false;
          warp-mouse-to-focus.enable = lib.mkDefault false;
        };

        # Disable hot corners (overview on top-left hover)
        gestures.hot-corners.enable = lib.mkDefault false;

        # Layout
        layout = {
          gaps = lib.mkDefault 8;
          center-focused-column = lib.mkDefault "never";
          empty-workspace-above-first = lib.mkDefault true;

          border = {
            enable = lib.mkDefault true;
            width = lib.mkDefault 2;
            active.color = lib.mkDefault "#89b4fa";
            inactive.color = lib.mkDefault "#313244";
          };

          focus-ring.enable = lib.mkDefault false;

          preset-column-widths = [
            { proportion = 1.0 / 2.0; }
            { proportion = 1.0; }
          ];

          default-column-width = {
            proportion = lib.mkDefault 1.0;
          };
        };

        # Keybindings
        binds = {
          # Launch apps
          "Mod+Return".action.spawn = lib.getExe pkgs.ghostty;
          "Mod+Space" = {
            repeat = false;
            action.spawn = [
              "vicinae"
              "toggle"
            ];
          };

          # Window management
          "Mod+Q".action.close-window = [ ];
          # Toggle the focused column between the 50% and 100% presets.
          "Mod+F".action.switch-preset-column-width = [ ];
          "Mod+Shift+F".action.fullscreen-window = [ ];
          "Mod+R".action.switch-preset-column-width = [ ];
          "Mod+Tab".action.toggle-overview = [ ];

          "Print".action.screenshot = [ ];
          "Mod+Print".action.screenshot-screen = [ ];
          "Mod+Ctrl+Q".action.quit = {
            # skip-confirmation = true;
          };

          # Floating (Alt key)
          "Mod+Alt+F".action.toggle-window-floating = [ ];
          "Mod+Alt+Shift+F".action.switch-focus-between-floating-and-tiling = [ ];

          # Focus windows (Arrow keys)
          "Mod+Left".action.focus-column-left = [ ];
          "Mod+Right".action.focus-column-right = [ ];
          "Mod+Up".action.focus-window-or-workspace-up = [ ];
          "Mod+Down".action.focus-window-or-workspace-down = [ ];

          # Focus windows (HJKL)
          "Mod+H".action.focus-column-left = [ ];
          "Mod+L".action.focus-column-right = [ ];
          "Mod+K".action.focus-window-or-workspace-up = [ ];
          "Mod+J".action.focus-window-or-workspace-down = [ ];

          # Focus workspaces/monitors (Ctrl+Arrow keys)
          "Mod+Ctrl+Left".action.focus-monitor-left = [ ];
          "Mod+Ctrl+Right".action.focus-monitor-right = [ ];
          "Mod+Ctrl+Up".action.focus-workspace-up = [ ];
          "Mod+Ctrl+Down".action.focus-workspace-down = [ ];

          # Focus workspaces/monitors (Ctrl+HJKL)
          "Mod+Ctrl+H".action.focus-monitor-left = [ ];
          "Mod+Ctrl+L".action.focus-monitor-right = [ ];
          "Mod+Ctrl+K".action.focus-workspace-up = [ ];
          "Mod+Ctrl+J".action.focus-workspace-down = [ ];

          # Remote display recovery: bring the other monitor's active workspace here.
          # This is the closest Niri equivalent to swapping monitor contents.
          "Mod+Ctrl+Shift+S".action.spawn = [
            "sh"
            "-c"
            "niri msg action focus-monitor-previous && niri msg action move-workspace-to-monitor-next"
          ];

          # Move windows (Shift+Arrow keys)
          "Mod+Shift+Left".action.move-column-left-or-to-monitor-left = [ ];
          "Mod+Shift+Right".action.move-column-right-or-to-monitor-right = [ ];
          "Mod+Shift+Up".action.move-window-up-or-to-workspace-up = [ ];
          "Mod+Shift+Down".action.move-window-down-or-to-workspace-down = [ ];

          # Move windows (Shift+HJKL)
          "Mod+Shift+H".action.move-column-left-or-to-monitor-left = [ ];
          "Mod+Shift+L".action.move-column-right-or-to-monitor-right = [ ];
          "Mod+Shift+K".action.move-window-up-or-to-workspace-up = [ ];
          "Mod+Shift+J".action.move-window-down-or-to-workspace-down = [ ];

          # Move window to workspace (Ctrl+Shift+Arrow keys)
          "Mod+Ctrl+Shift+Left".action.move-window-to-monitor-left = [ ];
          "Mod+Ctrl+Shift+Right".action.move-window-to-monitor-right = [ ];
          "Mod+Ctrl+Shift+Up".action.move-window-to-workspace-up = [ ];
          "Mod+Ctrl+Shift+Down".action.move-window-to-workspace-down = [ ];

          # Move window to workspace (Ctrl+Shift+HJKL)
          "Mod+Ctrl+Shift+H".action.move-window-to-monitor-left = [ ];
          "Mod+Ctrl+Shift+L".action.move-window-to-monitor-right = [ ];
          "Mod+Ctrl+Shift+K".action.move-window-to-workspace-up = [ ];
          "Mod+Ctrl+Shift+J".action.move-window-to-workspace-down = [ ];

          # Workspaces (number keys)
          "Mod+1".action.focus-workspace = 1;
          "Mod+2".action.focus-workspace = 2;
          "Mod+3".action.focus-workspace = 3;
          "Mod+4".action.focus-workspace = 4;
          "Mod+5".action.focus-workspace = 5;
          # Workspaces Move (Shift+number keys)
          "Mod+Shift+1".action.move-window-to-workspace = 1;
          "Mod+Shift+2".action.move-window-to-workspace = 2;
          "Mod+Shift+3".action.move-window-to-workspace = 3;
          "Mod+Shift+4".action.move-window-to-workspace = 4;
          "Mod+Shift+5".action.move-window-to-workspace = 5;

          # Volume keys
          "XF86AudioRaiseVolume".action.spawn = [
            (lib.getExe' pkgs.wireplumber "wpctl")
            "set-volume"
            "@DEFAULT_AUDIO_SINK@"
            "0.05+"
          ];
          "XF86AudioLowerVolume".action.spawn = [
            (lib.getExe' pkgs.wireplumber "wpctl")
            "set-volume"
            "@DEFAULT_AUDIO_SINK@"
            "0.05-"
          ];
          "XF86AudioMute".action.spawn = [
            (lib.getExe' pkgs.wireplumber "wpctl")
            "set-mute"
            "@DEFAULT_AUDIO_SINK@"
            "toggle"
          ];

        };
      };
    };
}
