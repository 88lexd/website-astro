# Google Contacts MCP

This chart deploys the `google-contacts-mcp` FastMCP server into Kubernetes with persistent OAuth state storage and an `HTTPRoute` via Gateway API (`kgateway-proxy`).

## Prerequisite

Create the namespace and the secret containing your OAuth and JWT credentials:

```shell
kubectl create namespace contacts-mcp

kubectl create secret generic contacts-mcp-secrets \
  --namespace contacts-mcp \
  --from-literal=GOOGLE_CLIENT_ID="your-client-id" \
  --from-literal=GOOGLE_CLIENT_SECRET="your-client-secret" \
  --from-literal=ALLOWED_EMAIL="you@example.com" \
  --from-literal=JWT_SIGNING_KEY="$(openssl rand -hex 32)"
```

## How to Install

To install or upgrade this chart manually:

```shell
helm upgrade --install contacts-mcp \
  --namespace contacts-mcp \
  --create-namespace \
  .
```

## Argo Managed

Once managed by Argo CD (see `argo-cd-apps` directory), delete any local Helm release secret after confirming Argo sync is working so Helm isn't accidentally used to manage it directly.

## Validation

Check the provisioned resources:

```shell
kubectl get all,pvc,httproute -n contacts-mcp
```
