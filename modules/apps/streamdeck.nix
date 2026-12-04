{ inputs, ... }:
{
  # Package, user service and docs live in github:neolectron/systemcontrol.
  flake.modules.homeManager.streamdeck = {
    imports = [ inputs.systemcontrol.homeManagerModules.default ];
    # Traces, metrics and logs to the local Maple container (`systemcontrol-maple`,
    # OTLP/HTTP and its dashboard on 127.0.0.1:4319). Unreachable, they are dropped.
    systemd.user.services.systemcontrol.Service.Environment = [
      "OTEL_EXPORTER_OTLP_ENDPOINT=http://127.0.0.1:4319"
      "OTEL_TRACES_EXPORTER=otlp"
      "OTEL_METRICS_EXPORTER=otlp"
      "OTEL_LOGS_EXPORTER=otlp"
    ];
  };
}
