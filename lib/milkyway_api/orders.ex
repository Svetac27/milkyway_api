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
  Returns member basket items with products preloaded, with optional filtering and sorting.

  Supported filters:
  - closed: boolean filter
  - order: field to order by (e.g., "inserted_at")
  - desc: comma-separated list of fields to sort in descending order
  """
  def list_registrator_for_member(member_id, filters \\ %{}) do
    RegistrationItem
    |> where([registration_item], registration_item.member_id == ^member_id)
    |> apply_filters(filters)
    |> preload([:product, :member])
    |> Repo.all()
  end

  @doc """
  Returns all basket items with their products preloaded, with optional filtering and sorting.

  Supported filters:
  - closed: boolean filter
  - order: field to order by (e.g., "inserted_at")
  - desc: comma-separated list of fields to sort in descending order
  """
  def list_registrator(filters \\ %{}) do
    RegistrationItem
    |> apply_filters(filters)
    |> preload([:product, :member])
    |> Repo.all()
  end

  defp apply_filters(query, filters) do
    query
    |> apply_closed_filter(Map.get(filters, :closed))
    |> apply_order_filter(Map.get(filters, :order))
    |> apply_asc_filters(Map.get(filters, :asc))
    |> apply_desc_filters(Map.get(filters, :desc))
  end

  defp apply_closed_filter(query, nil), do: query

  defp apply_closed_filter(query, closed_value) when is_binary(closed_value) do
    closed =
      case String.downcase(closed_value) do
        "true" -> true
        "false" -> false
        _ -> nil
      end

    if is_nil(closed), do: query, else: where(query, [r], r.closed == ^closed)
  end

  defp apply_closed_filter(query, closed) when is_boolean(closed) do
    where(query, [r], r.closed == ^closed)
  end

  defp apply_closed_filter(query, _), do: query

  defp apply_order_filter(query, nil), do: query

  defp apply_order_filter(query, order_field) when is_binary(order_field) do
    case String.downcase(order_field) do
      "inserted_at" -> order_by(query, [r], asc: r.inserted_at)
      "updated_at" -> order_by(query, [r], asc: r.updated_at)
      "id" -> order_by(query, [r], asc: r.id)
      "closed" -> order_by(query, [r], asc: r.closed)
      _ -> query
    end
  end

  defp apply_order_filter(query, _), do: query

  defp apply_asc_filters(query, nil), do: query

  defp apply_asc_filters(query, asc_fields) when is_binary(asc_fields) do
    asc_list =
      asc_fields
      |> String.split(",")
      |> Enum.map(&String.trim/1)
      |> Enum.map(&String.downcase/1)

    query_with_joins = ensure_joins_for_fields(query, asc_list)
    Enum.reduce(asc_list, query_with_joins, &apply_single_asc_field/2)
  end

  defp apply_asc_filters(query, _), do: query

  defp apply_single_asc_field(field, query) do
    case field do
      "inserted_at" -> order_by(query, [r], asc: r.inserted_at)
      "updated_at" -> order_by(query, [r], asc: r.updated_at)
      "id" -> order_by(query, [r], asc: r.id)
      "closed" -> order_by(query, [r], asc: r.closed)
      "product.title" -> order_by(query, [r, p], asc: p.title)
      "product.price" -> order_by(query, [r, p], asc: p.price)
      "member.last_name" -> apply_member_field_order(query, :asc, :last_name)
      "member.name" -> apply_member_field_order(query, :asc, :name)
      "member.email" -> apply_member_field_order(query, :asc, :email)
      _ -> query
    end
  end

  defp apply_member_field_order(query, direction, field_name) do
    # Determine binding based on number of joins (0 = no joins, 1 = member only, 2+ = product + member)
    join_count = Enum.count(query.joins)

    if join_count >= 2 do
      # Product and member both joined
      case {direction, field_name} do
        {:asc, :last_name} -> order_by(query, [r, p, m], asc: m.last_name)
        {:asc, :name} -> order_by(query, [r, p, m], asc: m.name)
        {:asc, :email} -> order_by(query, [r, p, m], asc: m.email)
        {:desc, :last_name} -> order_by(query, [r, p, m], desc: m.last_name)
        {:desc, :name} -> order_by(query, [r, p, m], desc: m.name)
        {:desc, :email} -> order_by(query, [r, p, m], desc: m.email)
      end
    else
      # Only member joined
      case {direction, field_name} do
        {:asc, :last_name} -> order_by(query, [r, m], asc: m.last_name)
        {:asc, :name} -> order_by(query, [r, m], asc: m.name)
        {:asc, :email} -> order_by(query, [r, m], asc: m.email)
        {:desc, :last_name} -> order_by(query, [r, m], desc: m.last_name)
        {:desc, :name} -> order_by(query, [r, m], desc: m.name)
        {:desc, :email} -> order_by(query, [r, m], desc: m.email)
      end
    end
  end

  defp apply_desc_filters(query, nil), do: query

  defp apply_desc_filters(query, desc_fields) when is_binary(desc_fields) do
    desc_list =
      desc_fields
      |> String.split(",")
      |> Enum.map(&String.trim/1)
      |> Enum.map(&String.downcase/1)

    # Build query with joins if needed and apply ordering
    query_with_joins = ensure_joins_for_fields(query, desc_list)
    Enum.reduce(desc_list, query_with_joins, &apply_single_desc_field/2)
  end

  defp apply_desc_filters(query, _), do: query

  defp ensure_joins_for_fields(query, fields) do
    needs_product = Enum.any?(fields, &String.starts_with?(&1, "product."))
    needs_member = Enum.any?(fields, &String.starts_with?(&1, "member."))

    query
    |> then(fn q ->
      if needs_product, do: join(q, :left, [r], p in assoc(r, :product)), else: q
    end)
    |> then(fn q ->
      if needs_member do
        # Correctly bind based on whether product was joined
        if needs_product do
          join(q, :left, [r, p], m in assoc(r, :member))
        else
          join(q, :left, [r], m in assoc(r, :member))
        end
      else
        q
      end
    end)
  end

  defp apply_single_desc_field(field, query) do
    case field do
      "inserted_at" -> order_by(query, [r], desc: r.inserted_at)
      "updated_at" -> order_by(query, [r], desc: r.updated_at)
      "id" -> order_by(query, [r], desc: r.id)
      "closed" -> order_by(query, [r], desc: r.closed)
      "product.title" -> order_by(query, [r, p], desc: p.title)
      "product.price" -> order_by(query, [r, p], desc: p.price)
      "member.last_name" -> apply_member_field_order(query, :desc, :last_name)
      "member.name" -> apply_member_field_order(query, :desc, :name)
      "member.email" -> apply_member_field_order(query, :desc, :email)
      _ -> query
    end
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
