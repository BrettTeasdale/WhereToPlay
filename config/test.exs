import Config

config :ash,
  policies: [show_policy_breakdowns?: true],
  keyset_signing_secret: "ulg2esFXgxEiyZgcO4T38rcoi7BhXFC/no8bK6ruCFc",
  disable_async?: true

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :wheretoplay, Wheretoplay.Repo,
  database: Path.expand("../wheretoplay_test.db", __DIR__),
  pool_size: 5,
  pool: Ecto.Adapters.SQL.Sandbox

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :wheretoplay, WheretoplayWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "AEEaq9FpHzgfxM/qtnvLucDPEC+8xr9UkfAFLBvXQJDlvXZQka/28/Ssv9YQ08ZG",
  server: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true
