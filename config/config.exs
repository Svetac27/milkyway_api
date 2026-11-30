# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :milkyway_api,
  ecto_repos: [MilkywayApi.Repo],
  generators: [timestamp_type: :utc_datetime]

# Configure the endpoint
config :milkyway_api, MilkywayApiWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: MilkywayApiWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: MilkywayApi.PubSub,
  live_view: [signing_salt: "JNBL1Kb0"]


config :milkyway_api, Oban,
  repo: MilkywayApi.Repo,
  queues: [default: 5],
  cron: [
    crontab: [
      {"*/30 * * * *", MilkywayApi.Workers.DailyJob}
    ]
  ]
  # OBAN CRON SCHEDULES
  #   Schedule	Runs
  #   "0 6 * * *"	Daily at 06:00
  #   "0 0 * * *"	Daily at midnight
  #   "*/30 * * * *"	Every 30 minutes
  #   "0 9 * * 1"	Mondays at 09:00


  # Configure the mailer
#
# By default it uses the "Local" adapter which stores the emails
# locally. You can see the emails in your browser, at "/dev/mailbox".
#
# For production it's recommended to configure a different adapter
# at the `config/runtime.exs`.
config :milkyway_api, MilkywayApi.Mailer, adapter: Swoosh.Adapters.Local

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
