# TeslaMate Stack Helm Chart

Deploys a 100% self-hosted **TeslaMate** stack on Kubernetes, wired to your DigitalOcean `teslamotors/fleet-telemetry` instance over **Tailscale** via a custom Go ZMQ-to-WebSocket streaming bridge.

## Architecture

```text
DigitalOcean Droplet (Tailscale MagicDNS shortname: digi-ocean)
  └── teslamotors/fleet-telemetry (ZMQ PUB :5555)
              │
              │  Tailscale encrypted tunnel (MagicDNS)
              ▼
Kubernetes Namespace: teslamate
  ├── Deployment: teslamate-bridge
  │     ├── sidecar: tailscale/tailscale:stable  (NET_ADMIN + /dev/net/tun + TS_KUBE_SECRET)
  │     └── app:     88lexd/tesla-telemetry-bridge:v0.3.0  (ZMQ SUB -> Local Tesla REST/Auth API + WS :4460)
  │                       ▲
  │                       │ http:// & ws://teslamate-bridge:4460 (TESLA_API_HOST, TESLA_AUTH_HOST, TESLA_WSS_HOST)
  ├── Deployment: teslamate (UI :4000) ──────────► StatefulSet: teslamate-postgres (PostgreSQL 17, PVC)
  ├── Deployment: teslamate-grafana (UI :3000) ──► StatefulSet: teslamate-postgres (PVC for Grafana state)
  └── Gateway API HTTPRoutes (kgateway-proxy in kgateway-system)
        ├── http://teslamate.home         -> teslamate:4000
        ├── http://teslamate-grafana.home -> teslamate-grafana:3000
        └── http://teslamate-bridge.home  -> teslamate-bridge:4460 (status dashboard & read-only diagnostics)
```

## Prerequisites

### 1. Build and Push the Go Bridge Image

Before deploying, build and push the `88lexd/tesla-telemetry-bridge` container image from your `tesla-telemetry-bridge` Go repository.

Ensure `bridge.image.tag` in `values.yaml` matches the tag you pushed (default: `v0.3.0`).

### 2. Generate a Tailscale Auth Key

In the [Tailscale Admin Console](https://login.tailscale.com/admin/settings/keys):

1. Click **Generate auth key...**
2. Recommended settings:
   - **Reusable:** Enabled (handy if you ever delete `tailscale-state` and re-bootstrap)
   - **Ephemeral:** Disabled (state is persisted in Kubernetes Secret `tailscale-state` via `TS_KUBE_SECRET`)
   - **Pre-approved:** Enabled (if your tailnet requires device approval)
   - **Tags (optional):** If you use Tailscale ACL tags (e.g. `tag:k8s`), attach the tag and ensure your Tailscale ACL policy allows it to reach `digi-ocean:5555`.
3. Copy the generated `tskey-auth-...` key for Step 4 below.

> **Note on Tailscale MagicDNS & Split DNS:**
> The Tailscale sidecar runs with `TS_ACCEPT_DNS=true`, which configures MagicDNS (`100.100.100.100` + your tailnet search domain) in the pod's `/etc/resolv.conf` so the shortname `digi-ocean` resolves automatically without exposing your tailnet domain in Git. Because the bridge only connects *outbound* to Tailscale (and TeslaMate connects *inbound* to the bridge via its Kubernetes Service), CoreDNS is not required inside the bridge pod. If you ever need `*.svc.cluster.local` lookups inside a Tailscale-enabled pod, add a **Split DNS** entry in Tailscale Admin Console → **DNS** mapping `cluster.local` to your CoreDNS ClusterIP (`kubectl get svc -n kube-system kube-dns -o jsonpath='{.spec.clusterIP}'`).

### 3. Create the Namespace (First-Time / Manual Deploy)

If deploying via Argo CD, merging this branch will automatically create the `teslamate` namespace from `infra/manifests/namespaces/teslamate.yaml` (which includes `pod-security.kubernetes.io/enforce: privileged` required on Talos Linux for Tailscale's `NET_ADMIN` and `/dev/net/tun`).

If creating secrets before Argo CD syncs, apply the namespace manifest first:

```bash
kubectl apply -f infra/manifests/namespaces/teslamate.yaml
```

### 4. Create Required Kubernetes Secrets

Secrets are intentionally managed out-of-band and **never committed to Git**.

#### A. Tailscale Auth Secret (`tailscale-auth`)

```bash
kubectl -n teslamate create secret generic tailscale-auth \
  --from-literal=TS_AUTHKEY='tskey-auth-REPLACE_WITH_YOUR_KEY'
```

*(Tailscale's `containerboot` will automatically create and maintain a separate `tailscale-state` Secret using the chart's ServiceAccount & Role to persist node keys across pod restarts.)*

#### B. TeslaMate, PostgreSQL & Grafana Secret (`teslamate-secrets`)

Generate strong random values and create the secret:

```bash
ENCRYPTION_KEY=$(openssl rand -hex 32)
DATABASE_PASS=$(openssl rand -hex 24)
GRAFANA_ADMIN_PASS=$(openssl rand -hex 16)

kubectl -n teslamate create secret generic teslamate-secrets \
  --from-literal=ENCRYPTION_KEY="${ENCRYPTION_KEY}" \
  --from-literal=DATABASE_PASS="${DATABASE_PASS}" \
  --from-literal=GF_SECURITY_ADMIN_PASSWORD="${GRAFANA_ADMIN_PASS}"

# Save these in your password manager! Losing ENCRYPTION_KEY requires re-authenticating TeslaMate.
echo "GRAFANA_ADMIN_PASS=${GRAFANA_ADMIN_PASS}"
```

## How to Deploy

### Option A — Argo CD (Recommended / Production)

This repository's `root-app` automatically discovers:
- Namespace: `infra/manifests/namespaces/teslamate.yaml`
- Argo CD Application: `infra/argo-cd-apps/apps/teslamate.yaml`

Once your secrets exist in the `teslamate` namespace and you merge the `teslamate` branch into `main`, Argo CD will automatically sync and deploy the chart.

### Option B — Manual Helm Deployment (Local Testing)

```bash
cd infra/charts/teslamate

# Dry-run render to inspect generated manifests
helm template teslamate . --namespace teslamate

# Install or upgrade directly
helm upgrade teslamate . \
  --install \
  --namespace teslamate
```

To override hostnames or image tags during testing:

```bash
helm upgrade teslamate . \
  --install \
  --namespace teslamate \
  --set bridge.image.tag=v0.1.0 \
  --set teslamate.httpRoute.host=teslamate.home \
  --set grafana.httpRoute.host=teslamate-grafana.home
```

## DNS Setup

Create local DNS records (Pi-hole / router / `/etc/hosts`) pointing the hostnames to your `kgateway-proxy` LoadBalancer IP:

- `teslamate.home` → `<kgateway-proxy-lb-ip>`
- `teslamate-grafana.home` → `<kgateway-proxy-lb-ip>`
- `teslamate-bridge.home` → `<kgateway-proxy-lb-ip>`

## Verification & Troubleshooting

### 1. Check All Pods and PVCs

```bash
kubectl -n teslamate get pods,svc,pvc,httproute
```

### 2. Verify Tailscale Sidecar & Connectivity to DigitalOcean

```bash
# Check Tailscale sidecar logs
kubectl -n teslamate logs deploy/teslamate-bridge -c tailscale

# Check Tailscale status & ping your DigitalOcean droplet from the sidecar
kubectl -n teslamate exec deploy/teslamate-bridge -c tailscale -- tailscale status
kubectl -n teslamate exec deploy/teslamate-bridge -c tailscale -- tailscale ping digi-ocean
```

### 3. Verify the Go Telemetry Bridge

Open the built-in status dashboard directly in your browser at **`http://teslamate-bridge.home`** (auto-refreshes every 5s and displays ZMQ status, bridge metrics, live/cached vehicle telemetry even while asleep, and quick links to `/status`, `/debug/state`, `/metrics`, `/readyz`, `/healthz`, and `/api/1/products`).

Or check from the CLI without port-forwarding:

```bash
# Check bridge logs
kubectl -n teslamate logs deploy/teslamate-bridge -c tesla-telemetry-bridge

# Inspect live bridge diagnostics (/status), readiness (/readyz), or Prometheus metrics (/metrics)
curl -s http://teslamate-bridge.home/readyz
curl -s http://teslamate-bridge.home/status | jq
curl -s http://teslamate-bridge.home/metrics
```

You should see `"zmq_connected": true` and your vehicle VIN appearing under `stats.vehicles` once `fleet-telemetry` emits data.

### 4. Verify TeslaMate & Grafana

```bash
kubectl -n teslamate logs deploy/teslamate -f
kubectl -n teslamate logs statefulset/teslamate-postgres
kubectl -n teslamate logs deploy/teslamate-grafana
```

- Open **TeslaMate** at `http://teslamate.home`.
  - When `bridge.mockApi: true` (default — 100% Fleet Telemetry, zero Owner API), fetch a local dummy JWT directly from the bridge and paste both values into TeslaMate's Sign In form:
    ```bash
    kubectl -n teslamate port-forward svc/teslamate-bridge 4460:4460 &
    curl -s http://localhost:4460/token | jq
    ```
    Paste the returned `access_token` and `refresh_token` into `http://teslamate.home` and click **Sign in**. TeslaMate will automatically refresh against the local bridge forever without ever calling Tesla's cloud API.
  - Ensure your `kgateway-proxy` has [listener-policy.yaml](../../manifests/kgateway-proxy/listener-policy.yaml) applied so Phoenix LiveView WebSockets work.
- Open **Grafana** at `http://teslamate-grafana.home` (username `admin`, password from `GF_SECURITY_ADMIN_PASSWORD` in `teslamate-secrets`).

## Key `values.yaml` Reference

| Value | Default | Description |
|---|---|---|
| `secrets.existingSecret` | `teslamate-secrets` | Secret holding `ENCRYPTION_KEY`, `DATABASE_PASS`, `GF_SECURITY_ADMIN_PASSWORD` |
| `bridge.enabled` | `true` | Deploy Go telemetry bridge + Tailscale sidecar and set `TESLA_WSS_HOST` on TeslaMate |
| `bridge.mockApi` | `true` | Point TeslaMate `TESLA_API_HOST` & `TESLA_AUTH_HOST` at the local bridge (zero Owner API) |
| `bridge.image.repository` | `88lexd/tesla-telemetry-bridge` | Bridge Docker image repository |
| `bridge.image.tag` | `v0.3.0` | Bridge Docker image tag |
| `bridge.httpRoute.host` | `teslamate-bridge.home` | Hostname for bridge status dashboard & read-only diagnostics `HTTPRoute` |
| `bridge.zmqEndpoint` | `tcp://digi-ocean:5555` | Upstream DigitalOcean `fleet-telemetry` ZMQ endpoint (MagicDNS shortname) |
| `bridge.sleepGracePeriod` | `90s` | Delay after `DISCONNECTED` before marking vehicle `asleep` |
| `bridge.persistence.size` | `100Mi` | PVC storing `/data/state.json` across bridge pod restarts |
| `tailscale.authSecretName` | `tailscale-auth` | Pre-existing Secret containing `TS_AUTHKEY` |
| `tailscale.stateSecretName` | `tailscale-state` | Secret auto-managed by Tailscale via RBAC for persistent state |
| `tailscale.userspace` | `false` | Kernel TUN mode (`NET_ADMIN` + `/dev/net/tun`); set `true` to disable kernel TUN |
| `tailscale.acceptDns` | `true` | Enable MagicDNS resolution for `*.ts.net` |
| `teslamate.httpRoute.host` | `teslamate.home` | Hostname for TeslaMate `HTTPRoute` |
| `grafana.httpRoute.host` | `teslamate-grafana.home` | Hostname for Grafana `HTTPRoute` |
| `postgres.persistence.size` | `10Gi` | PostgreSQL PVC size (uses default `nfs-client` StorageClass) |
| `grafana.persistence.size` | `2Gi` | Grafana PVC size (uses default `nfs-client` StorageClass) |
