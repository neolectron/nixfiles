{ inputs, ... }:
{
  # Package, user service and docs live in github:neolectron/systemcontrol.
  flake.modules.homeManager.streamdeck =
    { config, lib, pkgs, ... }:
    let
      tokitoki = lib.getExe config.programs.tokitoki.package;
      # DeepSeek Harness keeps its Claude logins and history in one home per
      # account. Tokitoki scans the history of each, and polls a single Claude
      # login from ~/.claude: the home whose token is freshest (the account in
      # use). Expired logins are left alone, never refreshed from here.
      dshClaude = pkgs.writeShellApplication {
        name = "tokitoki-dsh-claude";
        runtimeInputs = [ pkgs.jq pkgs.coreutils ];
        text = ''
          homes=("$HOME"/.dsh/plugins/ai-accounts/homes/claude_*)
          paths=$(printf '%s/projects\n' "$HOME/.claude" "''${homes[@]}" | jq -R . | jq -sc .)
          file="$HOME/.config/tokitoki/config.json"
          mkdir -p "$(dirname "$file")"
          current=$(cat "$file" 2>/dev/null || echo '{}')
          jq --argjson paths "$paths" '.providers."claude-code".paths = $paths' <<<"$current" >"$file.tmp"
          mv "$file.tmp" "$file"
          now=$(( $(date +%s) * 1000 ))
          best="" best_expiry=0
          for home in "''${homes[@]}"; do
            [ -f "$home/.credentials.json" ] || continue
            expiry=$(jq -r '.claudeAiOauth.expiresAt // 0' "$home/.credentials.json")
            if [ "$expiry" -gt "$now" ] && [ "$expiry" -gt "$best_expiry" ]; then
              best=$home best_expiry=$expiry
            fi
          done
          [ -n "$best" ] || exit 0
          data="''${XDG_DATA_HOME:-$HOME/.local/share}/tokitoki"
          view=$(mktemp -d)
          trap 'rm -rf "$view"' EXIT
          ln -s "$best" "$view/.claude"
          HOME="$view" CLAUDE_CONFIG_DIR="$best" TOKITOKI_DATA_DIR="$data" TOKITOKI_CONFIG="$file" \
            ${tokitoki} poll --provider claude-code
        '';
      };
    in
    {
      imports = [
        inputs.systemcontrol.homeManagerModules.default
        inputs.tokitoki.homeManagerModules.default
      ];
      # AI account usage for the deck's tiles: tokitoki scans the agents' local
      # history and polls the providers' quotas with the logins on this machine.
      programs.tokitoki = {
        enable = true;
        poll = {
          enable = true;
          interval = "5min";
        };
      };
      # Codex reports its limits through the installed `codex` CLI. The DSH
      # Claude login is polled right after, never while the main poll holds its lock.
      systemd.user.services.tokitoki-poll.Service = {
        Environment = [ "PATH=/etc/profiles/per-user/${config.home.username}/bin:/run/current-system/sw/bin" ];
        ExecStartPost = lib.getExe dshClaude;
      };
      # Traces, metrics and logs to the local Maple container (`systemcontrol-maple`,
      # OTLP/HTTP and its dashboard on 127.0.0.1:4319). Unreachable, they are dropped.
      systemd.user.services.systemcontrol.Service.Environment = [
        "OTEL_EXPORTER_OTLP_ENDPOINT=http://127.0.0.1:4319"
        "OTEL_TRACES_EXPORTER=otlp"
        "OTEL_METRICS_EXPORTER=otlp"
        "OTEL_LOGS_EXPORTER=otlp"
        "TOKITOKI_COMMAND=${tokitoki}"
      ];
    };
}
