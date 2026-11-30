defmodule MilkywayApi.Orders.RegistrationItem do
  use Ecto.Schema
  import Ecto.Changeset

  schema "registrator" do
    belongs_to :product, MilkywayApi.Catalog.Product
    belongs_to :buyer, MilkywayApi.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(registration_item, attrs) do
    registration_item
    |> cast(attrs, [:product_id, :buyer_id])
    |> validate_required([:product_id, :buyer_id])
    |> unique_constraint([:product_id, :buyer_id])
  end
end
