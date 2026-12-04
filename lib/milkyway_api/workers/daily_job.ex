defmodule MilkywayApi.Workers.DailyJob do
  use Oban.Worker, queue: :default, max_attempts: 3

  alias MilkywayApi.Orders

  require Logger

  @impl Oban.Worker
  def perform(%Oban.Job{}) do
    attrs = %{
      product_id: 500_001,
      member_id: 20_000_004,
      type: "month",
      closed: false,
      inserted_at: NaiveDateTime.utc_now(),
      updated_at: NaiveDateTime.utc_now()
    }

    case Orders.add_to_basket(attrs) do
      {:ok, registration} ->
        Logger.info("Created registration #{registration.id}")
        :ok

      {:error, reason} ->
        Logger.error("Registration creation failed: #{inspect(reason)}")
        {:error, reason}
    end
  end
end
