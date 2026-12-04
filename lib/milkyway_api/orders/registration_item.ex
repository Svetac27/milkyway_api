defmodule MilkywayApi.Orders.RegistrationItem do
  use Ecto.Schema
  import Ecto.Changeset

  schema "registrator" do
    belongs_to :product, MilkywayApi.Catalog.Product
    belongs_to :member, MilkywayApi.Accounts.Member
    field :type, :string
    field :closed, :boolean, default: false
    field :inserted_at, :utc_datetime
    field :updated_at, :utc_datetime
  end

  @doc false
  def changeset(registration_item, attrs) do
    registration_item
    |> cast(attrs, [:product_id, :member_id, :type, :closed, :inserted_at, :updated_at])
    |> validate_required([:product_id, :member_id, :closed, :inserted_at, :updated_at])
    |> unique_constraint([:product_id, :member_id])
    |> assoc_constraint(:product)
    |> assoc_constraint(:member)
  end
end
