defmodule MilkywayApi.Orders do
  @moduledoc """
  The Orders context.
  """

  import Ecto.Query, warn: false
  alias MilkywayApi.Repo

  alias MilkywayApi.Accounts.Member
  alias MilkywayApi.Catalog.Product
  alias MilkywayApi.Orders.RegistrationItem
  alias MilkywayApi.Orders.PurchaseRequest

  @doc """
  Returns the list of purchase_requests.

  ## Examples

      iex> list_purchase_requests()
      [%PurchaseRequest{}, ...]

  """
  def list_purchase_requests do
    Repo.all(PurchaseRequest)
  end

  @doc """
  Gets a single purchase_request.

  Raises `Ecto.NoResultsError` if the Purchase request does not exist.

  ## Examples

      iex> get_purchase_request!(123)
      %PurchaseRequest{}

      iex> get_purchase_request!(456)
      ** (Ecto.NoResultsError)

  """
  def get_purchase_request!(id), do: Repo.get!(PurchaseRequest, id)

  @doc """
  Creates a purchase_request.

  ## Examples

      iex> create_purchase_request(%{field: value})
      {:ok, %PurchaseRequest{}}

      iex> create_purchase_request(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_purchase_request(attrs) do
    %PurchaseRequest{}
    |> PurchaseRequest.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a purchase_request.

  ## Examples

      iex> update_purchase_request(purchase_request, %{field: new_value})
      {:ok, %PurchaseRequest{}}

      iex> update_purchase_request(purchase_request, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_purchase_request(%PurchaseRequest{} = purchase_request, attrs) do
    purchase_request
    |> PurchaseRequest.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a purchase_request.

  ## Examples

      iex> delete_purchase_request(purchase_request)
      {:ok, %PurchaseRequest{}}

      iex> delete_purchase_request(purchase_request)
      {:error, %Ecto.Changeset{}}

  """
  def delete_purchase_request(%PurchaseRequest{} = purchase_request) do
    Repo.delete(purchase_request)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking purchase_request changes.

  ## Examples

      iex> change_purchase_request(purchase_request)
      %Ecto.Changeset{data: %PurchaseRequest{}}

  """
  def change_purchase_request(%PurchaseRequest{} = purchase_request, attrs \\ %{}) do
    PurchaseRequest.changeset(purchase_request, attrs)
  end

  @doc """
  Adds a product to a member basket.
  """
  def add_to_basket(attrs) do
    %RegistrationItem{}
    |> RegistrationItem.changeset(attrs)
    |> Repo.insert()
    |> case do
      {:ok, registration_item} ->
        {:ok, Repo.preload(registration_item, [:product, :member])}

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  @doc """
  Returns member basket items with products preloaded.
  """
  def list_registrator_for_member(member_id) do
    RegistrationItem
    |> where([registration_item], registration_item.member_id == ^member_id)
    |> preload([:product, :member])
    |> Repo.all()
  end

  @doc """
  Returns all basket items with their products preloaded.
  """
  def list_registrator do
    RegistrationItem
    |> preload([:product, :member])
    |> Repo.all()
  end

  @doc """
  Returns members who added a product to basket.
  """
  def list_members_for_product(product_id) do
    Member
    |> join(:inner, [member], registration_item in RegistrationItem,
      on: registration_item.member_id == member.id
    )
    |> where([_member, registration_item], registration_item.product_id == ^product_id)
    |> distinct(true)
    |> Repo.all()
  end

  @doc """
  Returns products in member basket.
  """
  def list_basket_products_for_member(member_id) do
    Product
    |> join(:inner, [product], registration_item in RegistrationItem,
      on: registration_item.product_id == product.id
    )
    |> where([_product, registration_item], registration_item.member_id == ^member_id)
    |> Repo.all()
  end

  @doc """
  Gets a single basket item.

  Raises `Ecto.NoResultsError` if the basket item does not exist.
  """
  def get_registration_item!(id), do: Repo.get!(RegistrationItem, id)

  @doc """
  Gets a single basket item.

  Returns nil if the basket item does not exist.
  """
  def get_registration_item(id), do: Repo.get(RegistrationItem, id)

  @doc """
  Deletes a basket item.
  """
  def delete_registration_item(%RegistrationItem{} = registration_item) do
    Repo.delete(registration_item)
  end
end
