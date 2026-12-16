# Standalone

A standalone Docker image is available for situations where you want an Oban dashboard without
mounting Oban.Web within your application. This is useful for:

- Running the dashboard separately from your main application
- Monitoring jobs created by [Oban for Python][oban-py] applications

[oban-py]: https://github.com/oban-bg/oban-py

> #### Interaction with Oban {: .info}
> 
> The standalone dashboard never does any work of its own:
> 
> - It connects to an existing database with Oban tables already present
> - It does not run migrations or create tables
> - It does not process jobs or run plugins (`plugins: false`, `queues: false`)
> - Actions such as scaling a queue or cancelling a job affect the connected application
>
> When deploying to a production environment you should add authentication and potentially set
> read only mode.

## Quick Start

Pull and run the image with your database connection:

```bash
docker run -d \
  -e DATABASE_URL="postgres://user:pass@host:5432/myapp_prod" \
  -p 4000:4000 \
  ghcr.io/oban-bg/oban-dash
```

Then visit `http://localhost:4000/oban`.

When connecting to a database on your host machine, use `host.docker.internal` instead of
`localhost`:

```diff
 docker run -d \
-  -e DATABASE_URL="postgres://user:pass@host:5432/myapp_prod" \
+  -e DATABASE_URL="postgres://user:pass@host.docker.internal:5432/myapp_dev" \
   -p 4000:4000 \
   ghcr.io/oban-bg/oban-dash
```

The image is built for both `amd64` and `arm64` architectures. If you need to specify a platform
explicitly, use the `--platform` flag:

```diff
+docker run --platform linux/arm64 -d \
   -e DATABASE_URL="postgres://user:pass@host.docker.internal:5432/myapp_dev" \
   -p 4000:4000 \
   ghcr.io/oban-bg/oban-dash
```

## Configuration

All configuration is done through environment variables:

| Variable          | Required | Default    | Description                     |
| ----------------- | -------- | ---------- | ------------------------------- |
| `DATABASE_URL`    | Yes      | —          | PostgreSQL connection URL       |
| `BASIC_AUTH_PASS` | No       | —          | Basic auth password             |
| `BASIC_AUTH_USER` | No       | —          | Basic auth username             |
| `CLUSTER_HOSTS`   | No       | —          | Comma separated hosts to join   |
| `LOG_LEVEL`       | No       | `info`     | Log level                       |
| `OBAN_NOTIFIER`   | No       | `postgres` | Notifier, `postgres` or `pg`    |
| `OBAN_PREFIX`     | No       | `public`   | Oban table schema prefix        |
| `OBAN_READ_ONLY`  | No       | `false`    | Disable job actions when `true` |
| `POOL_SIZE`       | No       | `5`        | Database connection pool size   |
| `PORT`            | No       | `4000`     | HTTP port                       |
| `SECRET_KEY_BASE` | No       | random     | Secret for signing sessions     |

## Authentication & Authorization

A simple authentication mechanism is built in and enabled with environment variables. Enable HTTP
Basic Authentication by setting both `BASIC_AUTH_USER` and `BASIC_AUTH_PASS`:

```diff
 docker run -d \
   -e DATABASE_URL="postgres://user:pass@host.docker.internal:5432/myapp" \
+  -e BASIC_AUTH_USER="admin" \
+  -e BASIC_AUTH_PASS="secret" \
   -p 4000:4000 \
   ghcr.io/oban-bg/oban-dash
```

It's also possible to disable job actions such as cancel, retry, delete, etc. by enabling
read-only mode:

```diff
 docker run -d \
   -e DATABASE_URL="postgres://user:pass@host.docker.internal:5432/myapp" \
+  -e OBAN_READ_ONLY="true" \
   -p 4000:4000 \
   ghcr.io/oban-bg/oban-dash
```

### Secret Key

Sessions are signed and encrypted with a secret key. A random key is generated each time the
container boots, which is all a single container needs. Restarting the container expires existing
sessions and open dashboards reload themselves.

Containers that run as multiple replicas behind a load balancer must share a key, otherwise a
page rendered by one replica can't connect to another. Generate a key of at least 64 bytes with
`openssl rand -base64 48` and set it as `SECRET_KEY_BASE`:

```diff
 docker run -d \
   -e DATABASE_URL="postgres://user:pass@host.docker.internal:5432/myapp" \
+  -e SECRET_KEY_BASE="your_generated_secret" \
   -p 4000:4000 \
   ghcr.io/oban-bg/oban-dash
```

Treat the key like a password. Anybody that knows it can forge a dashboard session.

## Oban Pro

The published image works with databases managed by [Oban Pro][pro] in any language. It needs no
license key and no custom build. Pro features are detected from the tables in your database, so
once Pro's migrations have run the dashboard can:

- Edit global limits, rate limits, and partitioning for queues
- Browse workflows and archived jobs
- Create, edit, pause, and delete dynamic crons
- Create, edit, reorder, and delete pruning rules

The dashboard only stores those changes or broadcasts them to your nodes. They take effect when a
node runs the matching Pro feature.

### Building with Pro for Elixir

Two actions run Pro's Elixir code inside the dashboard itself:

- Cancelling and retrying an entire workflow
- Loading recorded output that's kept in an external storage backend

They're disabled in the published image, and everything else works without them. To enable them,
build the image with a license key for Oban Pro for Elixir:

```bash
git clone https://github.com/oban-bg/oban_web.git
cd oban_web/standalone
docker build \
  --build-arg OBAN_LICENSE_KEY="your_license_key" \
  -t oban-dash-pro .
```

Then run your custom image:

```bash
docker run -d \
  -e DATABASE_URL="postgres://user:pass@host.docker.internal:5432/myapp" \
  -p 4000:4000 \
  oban-dash-pro
```

[pro]: https://oban.pro

## Clustering

The dashboard uses the Postgres notifier by default, which works with any application connected to
the same database. Applications using the `Oban.Notifiers.PG` notifier, or the Erlang notifier in
Oban for Python, exchange notifications over distributed Erlang instead, and the dashboard must
join their cluster to see nodes and share metrics.

Set `OBAN_NOTIFIER` to `pg`, share the cluster's cookie through `RELEASE_COOKIE`, and list the hosts
to connect to in `CLUSTER_HOSTS`. The dashboard connects to every node registered with EPMD on those
hosts, and reaches the rest of the cluster from there:

```diff
 docker run -d \
   -e DATABASE_URL="postgres://user:pass@host.docker.internal:5432/myapp" \
+  -e OBAN_NOTIFIER="pg" \
+  -e RELEASE_COOKIE="shared-secret-cookie" \
+  -e CLUSTER_HOSTS="app-1,app-2" \
+  --hostname oban-dash \
   -p 4000:4000 \
   ghcr.io/oban-bg/oban-dash
```

Each node found on a host is dialed as `name@host`, and distribution only accepts a connection when
that's the node's real name. Hosts must be the names the nodes themselves use, such as `app-1` for
`myapp@app-1`, not a load balancer or a service name shared by several replicas. Otherwise, have
the application nodes connect to the dashboard instead.

The node is named `oban_dash@<hostname>` with short names. Give the container a stable hostname
that other nodes can resolve, so they can connect to the dashboard as well. For a cluster that uses
long names, override the distribution mode and node name:

```diff
+  -e RELEASE_DISTRIBUTION="name" \
+  -e RELEASE_NODE="oban_dash@oban-dash.internal" \
```

## DNS Resolution

The Docker image ships with a built-in [inetrc](https://www.erlang.org/doc/apps/erts/inet_config.html) file that configures the BEAM VM to use the system's native DNS resolver. This ensures compatibility with platforms that use custom internal DNS, such as Fly.io and Kubernetes with CoreDNS.

No additional configuration is required. To provide your own inetrc file, mount it and override `ERL_INETRC`:

```diff
 docker run -d \
   -e DATABASE_URL="postgres://user:pass@host.docker.internal:5432/myapp" \
+  -e ERL_INETRC="/app/custom_inetrc" \
+  -v ./my_inetrc:/app/custom_inetrc \
   -p 4000:4000 \
   ghcr.io/oban-bg/oban-dash
```

## Health Checks

The container exposes a health check endpoint at `/health` that returns `{"status":"ok"}`.
Docker's built-in `HEALTHCHECK` is configured to monitor this endpoint automatically, making the
image suitable for orchestration systems like Kubernetes or Amazon ECS.
