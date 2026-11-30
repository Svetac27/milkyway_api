defmodule MilkywayApiWeb.RegistrationController do
  use MilkywayApiWeb, :controller

  alias MilkywayApi.Catalog
  alias MilkywayApi.Orders

  def index(conn, _params) do
    user = conn.assigns[:current_user]

    with {:ok, user} <- require_auth(user),
         :ok <- require_member(user) do
      registration =
        if user.role == "admin" do
          Enum.map(Orders.list_registrator(), fn item ->
            %{id: item.id, member_id: item.member_id, product: item.product}
          end)
        else
          Orders.list_registration_products_for_member(user.id)
        end

      json(conn, %{data: registration})
    else
      {:error, status, message} ->
        conn |> put_status(status) |> json(%{error: message})
    end
  end

  def create(conn, %{"id" => product_id}) do
    user = conn.assigns[:current_user]

    with {:ok, user} <- require_auth(user),
         :ok <- require_member(user),
         product <- Catalog.get_product!(product_id),
         :ok <- forbid_owner(user, product.seller_id) do
      case Orders.add_to_registration(%{member_id: user.id, product_id: product.id}) do
        {:ok, _registration_item} ->
          conn
          |> put_status(:created)
          |> json(%{data: product})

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

  def delete(conn, %{"id" => id}) do
    user = conn.assigns[:current_user]

    with {:ok, user} <- require_auth(user),
         :ok <- require_member(user),
         registration_item <- Orders.get_registration_item(id),
         :ok <- verify_not_nil(registration_item),
         :ok <- require_owner(user, registration_item.member_id) do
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

  defp require_owner(%{role: "admin"}, _owner_id), do: :ok

  defp require_owner(user, owner_id) do
    if user.id == owner_id, do: :ok, else: {:error, :forbidden, "not_owner"}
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
end
