defmodule MilkywayApiWeb.RegistrationControllerTest do
  use MilkywayApiWeb.ConnCase, async: true

  alias MilkywayApi.Accounts
  alias MilkywayApi.Catalog
  alias MilkywayApi.Orders

  describe "registration" do
    test "member can add product to registration", %{conn: conn} do
      member = create_user!("member")
      seller = create_user!("seller")
      product = create_product!(seller.id)

      conn =
        conn
        |> put_user_auth(member)
        |> post("/api/products/#{product.id}/registration")

      assert %{"data" => returned_product} = json_response(conn, 201)
      assert returned_product["id"] == product.id
    end

    test "seller cannot add product to registration", %{conn: conn} do
      seller = create_user!("seller")
      product = create_product!(seller.id)

      conn =
        conn
        |> put_user_auth(seller)
        |> post("/api/products/#{product.id}/registration")

      assert %{"error" => "member_only"} = json_response(conn, 403)
    end

    test "admin can add any product to a registration", %{conn: conn} do
      admin = create_user!("admin")
      product = create_product!(admin.id)

      conn =
        conn
        |> put_user_auth(admin)
        |> post("/api/products/#{product.id}/registration")

      assert %{"data" => returned_product} = json_response(conn, 201)
      assert returned_product["id"] == product.id
    end

    test "member can list own registration products", %{conn: conn} do
      member = create_user!("member")
      seller = create_user!("seller")
      product = create_product!(seller.id)

      assert {:ok, _registration_item} =
               Orders.add_to_registration(%{member_id: member.id, product_id: product.id})

      conn =
        conn
        |> put_user_auth(member)
        |> get("/api/registration")

      assert %{"data" => products} = json_response(conn, 200)

      assert Enum.any?(products, fn registration_product ->
               registration_product["id"] == product.id
             end)
    end

    test "admin can list all registration items", %{conn: conn} do
      admin = create_user!("admin")
      member = create_user!("member")
      seller = create_user!("seller")
      product = create_product!(seller.id)

      assert {:ok, registration_item} =
               Orders.add_to_registration(%{member_id: member.id, product_id: product.id})

      conn =
        conn
        |> put_user_auth(admin)
        |> get("/api/registration")

      assert %{"data" => items} = json_response(conn, 200)

      assert Enum.any?(items, fn item ->
               item["id"] == registration_item.id and item["member_id"] == member.id and
                 item["product"]["id"] == product.id
             end)
    end

    test "member can delete own registration item", %{conn: conn} do
      member = create_user!("member")
      seller = create_user!("seller")
      product = create_product!(seller.id)

      assert {:ok, registration_item} =
               Orders.add_to_registration(%{member_id: member.id, product_id: product.id})

      conn =
        conn
        |> put_user_auth(member)
        |> delete("/api/registration/#{registration_item.id}")

      assert response(conn, 204)
      assert is_nil(Orders.get_registration_item(registration_item.id))
    end

    test "member cannot delete someone else's registration item", %{conn: conn} do
      member1 = create_user!("member")
      member2 = create_user!("member")
      seller = create_user!("seller")
      product = create_product!(seller.id)

      assert {:ok, registration_item} =
               Orders.add_to_registration(%{member_id: member1.id, product_id: product.id})

      conn =
        conn
        |> put_user_auth(member2)
        |> delete("/api/registration/#{registration_item.id}")

      assert %{"error" => "not_owner"} = json_response(conn, 403)
    end

    test "admin can delete any registration item", %{conn: conn} do
      admin = create_user!("admin")
      member = create_user!("member")
      seller = create_user!("seller")
      product = create_product!(seller.id)

      assert {:ok, registration_item} =
               Orders.add_to_registration(%{member_id: member.id, product_id: product.id})

      conn =
        conn
        |> put_user_auth(admin)
        |> delete("/api/registration/#{registration_item.id}")

      assert response(conn, 204)
      assert is_nil(Orders.get_registration_item(registration_item.id))
    end

    test "seller cannot delete registration item", %{conn: conn} do
      member = create_user!("member")
      seller = create_user!("seller")
      product = create_product!(seller.id)

      assert {:ok, registration_item} =
               Orders.add_to_registration(%{member_id: member.id, product_id: product.id})

      conn =
        conn
        |> put_user_auth(seller)
        |> delete("/api/registration/#{registration_item.id}")

      assert %{"error" => "member_only"} = json_response(conn, 403)
    end

    test "unauthenticated user cannot delete registration item", %{conn: conn} do
      member = create_user!("member")
      seller = create_user!("seller")
      product = create_product!(seller.id)

      assert {:ok, registration_item} =
               Orders.add_to_registration(%{member_id: member.id, product_id: product.id})

      conn = delete(conn, "/api/registration/#{registration_item.id}")

      assert %{"error" => "unauthorized"} = json_response(conn, 401)
    end

    test "delete non-existent registration item returns 404", %{conn: conn} do
      member = create_user!("member")

      conn =
        conn
        |> put_user_auth(member)
        |> delete("/api/registration/9999")

      assert %{"error" => "not_found"} = json_response(conn, 404)
    end
  end

  describe "product members" do
    test "seller owner can list members for product", %{conn: conn} do
      seller = create_user!("seller")
      member = create_user!("member")
      product = create_product!(seller.id)

      assert {:ok, _registration_item} =
               Orders.add_to_registration(%{member_id: member.id, product_id: product.id})

      conn =
        conn
        |> put_user_auth(seller)
        |> get("/api/products/#{product.id}/members")

      assert %{"data" => members} = json_response(conn, 200)
      assert Enum.any?(members, fn listed_member -> listed_member["id"] == member.id end)
    end

    test "non-owner seller cannot list members", %{conn: conn} do
      owner_seller = create_user!("seller")
      another_seller = create_user!("seller")
      product = create_product!(owner_seller.id)

      conn =
        conn
        |> put_user_auth(another_seller)
        |> get("/api/products/#{product.id}/members")

      assert %{"error" => "not_owner"} = json_response(conn, 403)
    end
  end

  defp create_user!(role) do
    {:ok, user} =
      Accounts.create_user(%{
        email: "#{role}-#{System.unique_integer([:positive])}@example.com",
        password: "password123",
        role: role
      })

    user
  end

  defp create_product!(seller_id) do
    {:ok, product} =
      Catalog.create_product(%{
        title: "Laptop",
        description: "Good condition",
        price: 1200,
        status: "active",
        location: "Belgrade",
        active: true,
        image: "some image",
        seller_id: seller_id
      })

    product
  end
end
