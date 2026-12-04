defmodule MilkywayApi.OrdersTest do
  use MilkywayApi.DataCase

  alias MilkywayApi.Orders

  describe "purchase_requests" do
    alias MilkywayApi.Orders.PurchaseRequest

    import MilkywayApi.AccountsFixtures
    import MilkywayApi.CatalogFixtures
    import MilkywayApi.OrdersFixtures

    @invalid_attrs %{message: nil, status: nil}

    test "list_purchase_requests/0 returns all purchase_requests" do
      purchase_request = purchase_request_fixture()
      assert Orders.list_purchase_requests() == [purchase_request]
    end

    test "get_purchase_request!/1 returns the purchase_request with given id" do
      purchase_request = purchase_request_fixture()
      assert Orders.get_purchase_request!(purchase_request.id) == purchase_request
    end

    test "create_purchase_request/1 with valid data creates a purchase_request" do
      member = user_fixture(%{role: "member"})
      product = product_fixture()

      valid_attrs = %{
        message: "some message",
        status: "pending",
        product_id: product.id,
        member_id: member.id
      }

      assert {:ok, %PurchaseRequest{} = purchase_request} =
               Orders.create_purchase_request(valid_attrs)

      assert purchase_request.message == "some message"
      assert purchase_request.status == "pending"
    end

    test "create_purchase_request/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Orders.create_purchase_request(@invalid_attrs)
    end

    test "update_purchase_request/2 with valid data updates the purchase_request" do
      purchase_request = purchase_request_fixture()
      update_attrs = %{message: "some updated message", status: "accepted"}

      assert {:ok, %PurchaseRequest{} = purchase_request} =
               Orders.update_purchase_request(purchase_request, update_attrs)

      assert purchase_request.message == "some updated message"
      assert purchase_request.status == "accepted"
    end

    test "update_purchase_request/2 with invalid data returns error changeset" do
      purchase_request = purchase_request_fixture()

      assert {:error, %Ecto.Changeset{}} =
               Orders.update_purchase_request(purchase_request, @invalid_attrs)

      assert purchase_request == Orders.get_purchase_request!(purchase_request.id)
    end

    test "delete_purchase_request/1 deletes the purchase_request" do
      purchase_request = purchase_request_fixture()
      assert {:ok, %PurchaseRequest{}} = Orders.delete_purchase_request(purchase_request)

      assert_raise Ecto.NoResultsError, fn ->
        Orders.get_purchase_request!(purchase_request.id)
      end
    end

    test "change_purchase_request/1 returns a purchase_request changeset" do
      purchase_request = purchase_request_fixture()
      assert %Ecto.Changeset{} = Orders.change_purchase_request(purchase_request)
    end
  end

  describe "registrator" do
    import MilkywayApi.AccountsFixtures
    import MilkywayApi.CatalogFixtures
    import MilkywayApi.OrdersFixtures

    test "add_to_basket/1 creates a basket item" do
      basket_item = basket_item_fixture()

      assert {:error, %Ecto.Changeset{}} =
               Orders.add_to_basket(%{
                 product_id: basket_item.product_id,
                 member_id: basket_item.member_id,
                 type: basket_item.type,
                 closed: basket_item.closed,
                 inserted_at: basket_item.inserted_at,
                 updated_at: basket_item.updated_at
               })
    end

    test "list_basket_products_for_member/1 returns member selected products" do
      member = user_fixture(%{role: "member"})
      product = product_fixture()

      assert {:ok, _basket_item} =
               Orders.add_to_basket(%{
                 product_id: product.id,
                 member_id: member.id,
                 type: "some type",
                 closed: false,
                 inserted_at: NaiveDateTime.utc_now(),
                 updated_at: NaiveDateTime.utc_now()
               })

      products = Orders.list_basket_products_for_member(member.id)
      assert Enum.any?(products, fn basket_product -> basket_product.id == product.id end)
    end

    test "list_members_for_product/1 returns members for product" do
      member = user_fixture(%{role: "member"})
      product = product_fixture()

      assert {:ok, _basket_item} =
               Orders.add_to_basket(%{
                 product_id: product.id,
                 member_id: member.id,
                 type: "some type",
                 closed: false,
                 inserted_at: NaiveDateTime.utc_now(),
                 updated_at: NaiveDateTime.utc_now()
               })

      members = Orders.list_members_for_product(product.id)
      assert Enum.any?(members, fn basket_member -> basket_member.id == member.id end)
    end
  end
end
