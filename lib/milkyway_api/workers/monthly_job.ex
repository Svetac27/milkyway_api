defmodule MilkywayApi.Workers.MonthlyJob do
  use Oban.Worker, queue: :default, max_attempts: 3

  require Logger

  @impl Oban.Worker
  def perform(%Oban.Job{}) do
    Logger.info("Running the monthly job")
    # Put your logic here:
    # update records, generate reports, send notifications, etc.

    :ok
  end
end
