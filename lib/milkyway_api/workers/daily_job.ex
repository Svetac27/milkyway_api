defmodule MilkywayApi.Workers.DailyJob do
  use Oban.Worker, queue: :default, max_attempts: 3

  require Logger

  @impl Oban.Worker
  def perform(%Oban.Job{}) do
    Logger.info("Running the daily job")
    IO.puts("Daily job executed every 30 minutes")
    # Put your logic here:
    # update records, generate reports, send notifications, etc.

    :ok
  end
end