# Databunker Pro Helm chart

## Install

```bash
helm repo add databunkerpro https://securitybunker.github.io/databunkerpro-setup
helm repo update
helm install databunkerpro databunkerpro/databunkerpro -f my-values.yaml
```

Without `-f my-values.yaml`, the chart also runs PostgreSQL and Redis in the cluster. For production, use an external database.

Then [generate the admin credentials](https://docs.databunker.org/pro/installation/generate-admin-credentials). Save the wrapping key: without it, your data cannot be decrypted.

## Choose the version

The chart runs the latest Databunker Pro by default. To use a fixed version, set it in `my-values.yaml`:

```yaml
image:
  tag: "0.14.38"
```

## Example values files

Copy the parts you need into `my-values.yaml`:

| File | Purpose |
| --- | --- |
| [external-postgresql.yaml](examples/external-postgresql.yaml) | External PostgreSQL |
| [external-mysql.yaml](examples/external-mysql.yaml) | External MySQL |
| [external-oracle.yaml](examples/external-oracle.yaml) | External Oracle Database |
| [smtp.yaml](examples/smtp.yaml) | Email |
| [ingress.yaml](examples/ingress.yaml) | Ingress with TLS |
| [version.yaml](examples/version.yaml) | Fixed Databunker Pro version |

## Main settings

See [values.yaml](values.yaml) for the full list.

| Setting | Default | Description |
| --- | --- | --- |
| `image.tag` | `latest` | Databunker Pro version |
| `replicaCount` | `1` | Number of Databunker Pro pods |
| `database.type` | `postgresql` | `postgresql`, `mysql` or `oracle` (external only) |
| `database.external` | `false` | Use your own database server |
| `database.externalConfig` | | Host, port, database name, user and SSL mode |
| `database.existingSecret.name` | | Your secret with the database password (key `password`) |
| `redis.enabled` | `true` | Use Redis |
| `redis.external` | `false` | Use your own Redis server, set in `redis.externalConfig` |
| `ingress.enabled` | `false` | Create an Ingress; also set `ingress.host` |
| `ssl.enabled` | `false` | HTTPS in Databunker Pro itself, see [SSL_SETUP.md](SSL_SETUP.md) |
| `smtp` | | Mail server |
| `networkPolicy.enabled` | `false` | Create network policies |
| `config.existingSecret.name` | | Your secret with the wrapping key (key `wrapping-key`) |
| `config.databunker` | | Any other [databunker.yaml](files/defaults.yaml) setting |
| `extraEnv` | `[]` | Extra environment variables |

## Upgrade

Back up your database first, then:

```bash
helm repo update
helm upgrade databunkerpro databunkerpro/databunkerpro --reset-then-reuse-values -f my-values.yaml
```

This requires Helm 3.14 or later. If you run the `latest` version, restart to get a newer Databunker Pro without changing the chart:

```bash
kubectl rollout restart deployment/databunkerpro
```
