defmodule MilkywayApiWeb.RegistrationController do
  use MilkywayApiWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias MilkywayApi.Accounts
  alias MilkywayApi.Catalog
  alias MilkywayApi.Orders
  alias OpenApiSpex.Schema

  @registration_item_schema %Schema{
    type: :object,
    properties: %{
      id: %Schema{type: :integer},
      member: %Schema{
        type: :object,
        properties: %{
          id: %Schema{type: :integer},
          active: %Schema{type: :boolean},
          name: %Schema{type: :string, nullable: true},
          middle_name: %Schema{type: :string, nullable: true},
          last_name: %Schema{type: :string, nullable: true},
          email: %Schema{type: :string},
          inserted_at: %Schema{type: :string, format: :"date-time"},
          updated_at: %Schema{type: :string, format: :"date-time"}
        }
      },
      product: %Schema{
        type: :object,
        properties: %{
          id: %Schema{type: :integer},
          title: %Schema{type: :string},
          description: %Schema{type: :string},
          price: %Schema{type: :integer},
          status: %Schema{type: :string},
          location: %Schema{type: :string},
          active: %Schema{type: :boolean},
          image: %Schema{type: :string, nullable: true},
          seller_id: %Schema{type: :integer},
          inserted_at: %Schema{type: :string, format: :"date-time"},
          updated_at: %Schema{type: :string, format: :"date-time"}
        }
      },
      type: %Schema{type: :string},
      closed: %Schema{type: :boolean},
      inserted_at: %Schema{type: :string, format: :"date-time"},
      updated_at: %Schema{type: :string, format: :"date-time"}
    }
  }

  @registration_response %Schema{
    type: :object,
    properties: %{
      data: %Schema{
        type: :array,
        items: @registration_item_schema
      }
    }
  }

  @registration_item_response %Schema{
    type: :object,
    properties: %{data: @registration_item_schema}
  }

  @error_schema %Schema{type: :object, properties: %{error: %Schema{type: :string}}}
  @validation_schema %Schema{
    type: :object,
    properties: %{
      error: %Schema{type: :string},
      details: %Schema{
        type: :object,
        additionalProperties: %Schema{
          type: :array,
          items: %Schema{type: :string}
        }
      }
    }
  }

  @security [%{"bearerAuth" => []}]
  @id_param [id: [in: :path, type: :integer, required: true, description: "Registration Item ID"]]
  @unauthorized {"Authentication required", "application/json", @error_schema}
  @forbidden {"Access forbidden", "application/json", @error_schema}
  @not_found {"Registration item not found", "application/json", @error_schema}
  @invalid {"Validation failed", "application/json", @validation_schema}

  operation(:index,
    summary: "List registration items",
    description:
      "Get registration items. Admins see all or filter by member_id. Members must provide member_id.",
    security: @security,
    parameters: [
      member_id: [in: :query, type: :integer, required: false, description: "Member ID"],
      order: [
        in: :query,
        type: :string,
        required: false,
        description: "Order by field (inserted_at, updated_at, id, closed)"
      ],
      closed: [
        in: :query,
        type: :boolean,
        required: false,
        description: "Filter by closed status"
      ],
      asc: [
        in: :query,
        type: :string,
        required: false,
        description:
          "Comma-separated fields to sort ascending (e.g., inserted_at,product.title,member.last_name)"
      ],
      desc: [
        in: :query,
        type: :string,
        required: false,
        description:
          "Comma-separated fields to sort descending (e.g., inserted_at,product.title,member.last_name)"
      ]
    ],
    responses: [
      ok: {"Registration items list", "application/json", @registration_response},
      unauthorized: @unauthorized,
      forbidden: @forbidden
    ]
  )

  operation(:create,
    summary: "Add product to registration",
    description:
      "Add a product to a member registration. Product owner cannot register their own product.",
    security: @security,
    parameters: @id_param,
    request_body:
      {"Registration data", "application/json",
       %Schema{
         type: :object,
         properties: %{member_id: %Schema{type: :integer}},
         required: [:member_id]
       }},
    responses: [
      created: {"Product added to registration", "application/json", @registration_item_response},
      unauthorized: @unauthorized,
      forbidden: @forbidden,
      unprocessable_entity: @invalid
    ]
  )

  operation(:delete,
    summary: "Remove product from registration",
    description: "Remove a registration item.",
    security: @security,
    parameters: @id_param,
    responses: [
      no_content: "Registration item deleted",
      unauthorized: @unauthorized,
      forbidden: @forbidden,
      not_found: @not_found
    ]
  )

  def index(conn, params) do
    user = conn.assigns[:current_user]

    with {:ok, user} <- require_auth(user),
         :ok <- require_member(user),
         {:ok, member_id} <- resolve_index_member_id(user, params) do
      filters = extract_filters(params)

      registration =
        if is_nil(member_id),
          do: Orders.list_registrator(filters),
          else: Orders.list_registrator_for_member(member_id, filters)

      json(conn, %{data: Enum.map(registration, &serialize_registration_item/1)})
    else
      {:error, status, message} ->
        conn |> put_status(status) |> json(%{error: message})
    end
  end

  def create(conn, %{"id" => product_id} = params) do
    user = conn.assigns[:current_user]

    with {:ok, user} <- require_auth(user),
         :ok <- require_member(user),
         {:ok, member} <- resolve_member(user, params),
         product <- Catalog.get_product!(product_id),
         :ok <- forbid_owner(user, product.seller_id) do
      case Orders.add_to_basket(%{member_id: member.id, product_id: product.id}) do
        {:ok, registration_item} ->
          conn
          |> put_status(:created)
          |> json(%{data: serialize_registration_item(registration_item)})

        {:error, changeset} ->
          conn
          |> put_status(:unprocessable_entity)
          |> json(%{error: "validation_failed", details: changeset_errors(changeset)})
      end
    else
      {:error, status, message} ->
        conn |> put_status(status) |> json(%{error: message})
    end
  end

  def delete(conn, %{"id" => id} = params) do
    user = conn.assigns[:current_user]

    with {:ok, user} <- require_auth(user),
         :ok <- require_member(user),
         registration_item <- Orders.get_registration_item(id),
         :ok <- verify_not_nil(registration_item),
         :ok <- require_owner(user, registration_item.member_id, params) do
      Orders.delete_registration_item(registration_item)
      send_resp(conn, :no_content, "")
    else
      {:error, status, message} ->
        conn |> put_status(status) |> json(%{error: message})
    end
  end

  defp require_auth(nil), do: {:error, :unauthorized, "unauthorized"}
  defp require_auth(user), do: {:ok, user}

  defp require_member(%{role: role}) when role in ["member", "admin"], do: :ok
  defp require_member(_), do: {:error, :forbidden, "member_only"}

  defp forbid_owner(%{role: "admin"}, _seller_id), do: :ok

  defp forbid_owner(user, seller_id) do
    if user.id == seller_id, do: {:error, :forbidden, "cannot_buy_own_product"}, else: :ok
  end

  defp require_owner(%{role: "admin"}, _owner_id, _params), do: :ok

  defp require_owner(user, owner_id, params) do
    with {:ok, member} <- resolve_member(user, params) do
      if member.id == owner_id, do: :ok, else: {:error, :forbidden, "not_owner"}
    end
  end

  defp verify_not_nil(nil), do: {:error, :not_found, "not_found"}
  defp verify_not_nil(_), do: :ok

  defp changeset_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {k, v}, acc ->
        String.replace(acc, "%{#{k}}", to_string(v))
      end)
    end)
  end

  defp serialize_registration_item(item) do
    %{
      id: item.id,
      member: item.member,
      product: item.product,
      type: item.type,
      closed: item.closed,
      inserted_at: item.inserted_at,
      updated_at: item.updated_at
    }
  end

  defp resolve_index_member_id(%{role: "admin"} = user, params) do
    case Map.get(params, "member_id") do
      nil -> {:ok, nil}
      _member_id -> with {:ok, member} <- resolve_member(user, params), do: {:ok, member.id}
    end
  end

  defp resolve_index_member_id(user, params) do
    with {:ok, member} <- resolve_member(user, params) do
      {:ok, member.id}
    end
  end

  defp resolve_member(%{role: "admin"}, %{"member_id" => member_id}) do
    case Accounts.get_member(member_id) do
      nil -> {:error, :unprocessable_entity, "invalid_member_id"}
      member -> {:ok, member}
    end
  end

  defp resolve_member(%{role: "admin"}, _params),
    do: {:error, :unprocessable_entity, "member_id_required"}

  defp resolve_member(user, %{"member_id" => member_id}) do
    case Accounts.get_member(member_id) do
      nil ->
        {:error, :unprocessable_entity, "invalid_member_id"}

      member ->
        if member.email == user.email do
          {:ok, member}
        else
          {:error, :forbidden, "not_owner"}
        end
    end
  end

  defp resolve_member(_user, _params), do: {:error, :unprocessable_entity, "member_id_required"}

  defp extract_filters(params) do
    %{}
    |> add_filter(:closed, Map.get(params, "closed"))
    |> add_filter(:order, Map.get(params, "order"))
    |> add_filter(:asc, Map.get(params, "asc"))
    |> add_filter(:desc, Map.get(params, "desc"))
  end

  defp add_filter(filters, _key, nil), do: filters
  defp add_filter(filters, key, value), do: Map.put(filters, key, value)
end
