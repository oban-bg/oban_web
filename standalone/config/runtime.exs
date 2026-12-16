import Config

port = String.to_integer(System.get_env("PORT", "4000"))

config :oban_dash, ObanDash.Repo,
  url: System.fetch_env!("DATABASE_URL"),
  pool_size: String.to_integer(System.get_env("POOL_SIZE", "5")),
  show_sensitive_data_on_connection_error: true

# Sessions and LiveView tokens are signed with this key, so it can't be a value that ships with
# the image. Without one a random key is generated on each boot, which only works for a single
# container because every replica behind a load balancer must share the same key.
secret_key_base =
  case System.get_env("SECRET_KEY_BASE", "") do
    "" ->
      Base.encode64(:crypto.strong_rand_bytes(48))

    key when byte_size(key) >= 64 ->
      key

    _short ->
      raise ArgumentError, "expected SECRET_KEY_BASE to be at least 64 bytes"
  end

config :oban_dash, ObanDash.Endpoint,
  http: [port: port, ip: {0, 0, 0, 0}],
  url: [host: System.get_env("HOST", "localhost")],
  secret_key_base: secret_key_base,
  server: true

config :oban_dash,
  basic_auth_pass: System.get_env("BASIC_AUTH_PASS"),
  basic_auth_user: System.get_env("BASIC_AUTH_USER"),
  cluster_hosts: String.split(System.get_env("CLUSTER_HOSTS", ""), ",", trim: true),
  oban_notifier: System.get_env("OBAN_NOTIFIER", "postgres"),
  oban_prefix: System.get_env("OBAN_PREFIX", "public"),
  read_only: System.get_env("OBAN_READ_ONLY", "false") == "true"

config :logger, level: String.to_existing_atom(System.get_env("LOG_LEVEL", "info"))
