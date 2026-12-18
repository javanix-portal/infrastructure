# Observability stack

The checked-in local environment configures Alloy, VictoriaMetrics, VictoriaLogs and Grafana in monitoring.
Production persistence, ingress, alerts and tracing remain open in [TODO](../../TODO.md). This page describes
configuration and operational checks, not a new verification of a running cluster.

| Component | Role | Configuration |
|---|---|---|
| Alloy | Pod discovery, metric scrape/remote-write, log tailing | envs/local/alloy.yaml |
| VictoriaMetrics | Metrics storage and PromQL queries | envs/local/victoria-metrics.yaml |
| VictoriaLogs | Log storage and LogsQL queries | envs/local/victoria-logs.yaml |
| Grafana | Dashboards and data sources | envs/local/grafana.yaml and dashboards/ |

Install/update with scripts/install.sh local. Production uses its own environment values when implemented.
App emission/management-port requirements are in the [platform contract](../contracts/application-platform-v1.md#runtime-and-observability).
IdP's different probe/exposure behaviour belongs to its own operations guide.

## Discovery and retention

Alloy discovers app pod ports named management and scrapes /actuator/prometheus directly; these ports are private,
without an Ingress/Service port. App NetworkPolicies must permit the monitoring namespace. CNPG, the operator,
Traefik and kubelet/cAdvisor have their own scrape jobs in alloy.yaml. There is no Prometheus Operator/ServiceMonitor dependency.

Each scrape uses a metric-name keep-list. When a dashboard needs a new series, update the corresponding relabel
regex in alloy.yaml. Preserve app application labels and honor_labels to avoid duplicate exported_application series.
Logs carry namespace/pod/container/app labels. Alloy sends VL-Msg-Field for ECS message and other components' msg fields,
and drops blank lines. Exact retention, limits and keep-lists belong in the environment values, not a second version table here.

## Local queries

```bash
kubectl -n monitoring port-forward svc/grafana 3000:80
# Separate terminals, as needed:
kubectl -n monitoring port-forward svc/victoria-metrics 8428:8428
kubectl -n monitoring port-forward svc/victoria-logs 9428:9428
```

Grafana is at localhost:3000 (admin credentials are in its Secret). VictoriaMetrics UI is /vmui; VictoriaLogs UI is /select/vmui.
A local log query is {namespace="rwx"} | unpack_json; filter log.level for warnings/errors.
A metrics starting point is up{application="rwx"}. Verify the actual labels/time range before assuming a missing log is a collector failure.

## Dashboards and changes

Dashboards/data sources are provisioned by envs/local/grafana.yaml; custom JSON is under envs/local/dashboards/.
UI edits are experiments and may disappear with the pod; export useful changes back to the repository.
The overview includes app/database allowlists and fixed health tiles; adding an app requires reviewing those panels.
The logs dashboard derives its service values from the selected time range, so quiet services may not appear there.

Historical startup observations (December 2026, local k3d, not capacity guarantees): Alloy about 68 MiB,
VictoriaMetrics 53 MiB, VictoriaLogs 3 MiB and Grafana 136 MiB before accumulated data. Measure actual steady-state memory/disk
and node capacity rather than using those startup figures as resource limits. Alerts, alternate scrape annotations and
future Tempo/OTLP are separate open work; no production alert/recovery guarantee is implied by the local stack.
