# nixfiles

NixOS configuration using **flake-parts** + **import-tree**.
Every `.nix` file under `modules/` and `hosts/` is auto-imported as a flake-parts module.
Desktop runs the **niri** Wayland compositor with the **Noctalia** shell.

## Git workflow — everything committed, always

**Non-negotiable: this repository must never hold uncommitted or unpushed
work.** Every change, including a lone `flake.lock` from `nix flake update`
or `update-pins`, a formatter run, or a one-line fix, is committed and pushed
to `origin/main` before the task ends. No exceptions, no "I'll leave it for
the user".

- Work directly on `main`. Do not create feature branches or pull requests
  unless the user explicitly asks. If you work in a separate worktree (agent
  thread workspaces), fast-forward `main` in `~/dev/nixfiles` to your commit
  and push it; never leave work on a side branch.
- Before starting, run `git status --short` and `git log origin/main..main`
  in `~/dev/nixfiles`. If either shows leftover work, ask the user whether to
  commit or discard it, then resolve it in the same task.
- Commit as soon as a change is validated; do not batch it behind later steps.
  Commands that touch tracked files (`nix flake update`, `update-pins`,
  `nix fmt`, scripts) count as changes too.
- Before your final message, re-run `git status --short` and
  `git log origin/main..main` in `~/dev/nixfiles` (and in your worktree, if
  any). Both must print nothing. If they don't, you are not done.

The rebuild helper builds `~/dev/nixfiles` as-is, uncommitted changes
included, so stale changes there silently ship.

## Architecture

One file is one feature. It registers `flake.modules.nixos.<name>` and/or
`flake.modules.homeManager.<name>`, where `<name>` is the file name in
kebab-case. Both halves of an app live in the same file.

- `modules/` — reusable features, grouped by domain: `system/`, `desktop/`,
  `apps/`, `media/`, `gaming/`, `dev/`. `modules/flake/` holds flake-level
  outputs (options, packages, checks, apps), not features.
- `hosts/<hostname>/` — only that machine's choices. `default.nix` sets the
  username and lists the features; the other files hold host-only modules named
  `<hostname>-<file>` (hardware, boot, networking, desktop layout...).
- `packages/` — derivations built with `callPackage` (the pnpm workspace).

**Never put hardware values** (monitors, disk UUIDs, device workarounds) in
`modules/`. A flake input that loads graphics drivers follows the host
`nixpkgs`; do not add per-app flakes with their own `nixpkgs`.

## Commands

```bash
# Dry run — build but don't activate
scripts/nixos-rebuild-gui dry-activate --flake .#frostbit

# Apply only after the dry run passes
scripts/nixos-rebuild-gui switch --flake .#frostbit

# Evaluate without building (catches Nix-level errors fast)
nix flake check

# Update every flake input and pinned package (see docs/UPDATE_COMMANDS.md)
nix run .#update-pins
nix run .#update-pins -- --only <input-or-package>
```

Pinned packages under `packages/` follow `.codex/skills/nix-pinned-package/SKILL.md`:
each one declares `passthru.updateScript = packageUpdater.script { ... }` or a hold in
`scripts/update-pins.json`. Never write a per-package `update.ts`.

## Install and update workflow

For every package install, package update, flake-input update, or NixOS/Home
Manager configuration change:

Load and follow `.codex/skills/nixfiles-maintenance/SKILL.md`; the abbreviated
requirements below are mandatory for every agent.

1. Run `nix flake check`.
2. This repository uses NixOS-integrated Home Manager and has no standalone
   `homeConfigurations` output. Never run `home-manager switch`. Build and
   activate the integrated user's activation package instead:

   ```bash
   temporary_directory="$(mktemp -d /tmp/nixfiles-home-activation.XXXXXX)"
   temporary_link="$temporary_directory/result"
   nix build --out-link "$temporary_link" \
     .#nixosConfigurations.frostbit.config.home-manager.users.neolectron.home.activationPackage
   "$temporary_link/activate"
   unlink "$temporary_link"
   rmdir "$temporary_directory"
   ```

3. Run `scripts/nixos-rebuild-gui dry-activate --flake .#frostbit` and inspect
   the result. The helper opens the desktop authorization dialog, so the user
   enters the password in the GUI rather than an agent terminal. Its dedicated
   Polkit action remembers that authorization for five minutes, so the
   following switch normally needs no second password entry.
4. Only after the dry activation succeeds, run
   `scripts/nixos-rebuild-gui switch --flake .#frostbit`.
5. Never pass `--sudo`, type a password, ask the user to send a password, or
   pipe credentials through stdin. Do not call `pkexec` directly: its sanitized
   environment omits tools needed by some Nix evaluations; the helper supplies
   the required tool paths. Do not add password storage to a keyring or enable
   retained authorization for generic `pkexec`; the short-lived authorization
   must remain scoped to the fixed frostbit rebuild helper.

If an agent cannot display the authorization dialog, it must leave the switch
unapplied and give the user the exact helper command. It must not fall back to
an embedded password prompt.

After desktop runtime or graphics updates, verify the live session as well:
check Noctalia's bar layers with `niri msg --json layers`, open Vicinae with
`vicinae toggle`, and inspect fresh logs for EGL/OpenGL initialization failures.
A running Vicinae daemon alone is insufficient; it can crash when its window opens.
GL apps from flakes (Noctalia, Vicinae, Spotifast) follow the host nixpkgs so
their glibc can load the host Mesa driver. Never give an app a private Mesa with
`__EGL_VENDOR_LIBRARY_FILENAMES` or similar variables: a launcher exports it to
every program it starts, and Chrome, Steam or Electron apps then load two Mesa
versions and their GPU process crashes into software rendering.

## Commit Messages

Commit subjects created for this repository, whether by a person or an agent,
must use Conventional Commits:
`<type>[optional scope][!]: <imperative description>`.

Use a lowercase, specific type such as `feat`, `fix`, `docs`, `refactor`,
`test`, `build`, `ci`, `chore`, or `perf`. Avoid vague subjects such as
`WIP`, `update`, or `changes`.

## Stream Deck

Stream Deck Studio (`@systemcontrol/streamdeck`) and `@systemcontrol/linux` live in `~/dev/systemcontrol`
(`github:neolectron/systemcontrol`), consumed as the `systemcontrol` flake input.
Edit them there; here only `modules/apps/streamdeck.nix` and the frostbit udev
rule remain. Pick up a pushed change with `nix flake update systemcontrol`.

## MCP Tools

- **nixos** — use to look up NixOS/Home Manager option types and defaults before setting them.
- **arch-linux** — only `search_archwiki` works here. Package install, system diagnostics, and
  other Arch-specific features will fail on NixOS. Use the wiki for Linux concepts and drivers.

## Cloudflare CLI

Use the globally installed `cf` CLI for Cloudflare work. Check `cf --help` and use
`cf cli search` to discover current commands instead of assuming Wrangler syntax.
Some Worker operations may still delegate to Wrangler during the `cf` beta.

## Flakes Rules

### `lib.mkDefault` discipline

Use on **leaf values** (gaps, cursor size, font, keybinds) so hosts can override individual
values without losing the rest. Never wrap parent attrsets — `mkDefault` applies to the whole
value, so overriding one key forces the host to redefine them all.

```nix
# Right — each value independently overridable
layout.gaps = lib.mkDefault 8;
layout.border.width = lib.mkDefault 2;

# Wrong — overriding `gaps` forces host to also redefine `border.width`
layout = lib.mkDefault { gaps = 8; border.width = 2; };
```

Host authors override a default with a plain assignment (priority 100 beats mkDefault's 1000):
`layout.gaps = 16;`

### The three config scopes cannot see each other

Flake-parts `config`, NixOS `config`, and Home Manager `config` are separate.
A NixOS module cannot read HM values. HM _can_ read NixOS config via `osConfig`,
but this repo bridges scopes through `./modules/flake/options.nix` instead.
flake-options defines the options used in each host's `default.nix` and readable from any scope.

### Other

- Never hardcode home directories — derive from `"/home/${username}"`.
