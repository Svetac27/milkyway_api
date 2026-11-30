defmodule MilkywayApi.AccountsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `MilkywayApi.Accounts` context.
  """

  @doc """
  Generate a user.
  """
  def user_fixture(attrs \\ %{}) do
    {:ok, user} =
      attrs
      |> Enum.into(%{
        email: "user-#{System.unique_integer([:positive])}@example.com",
        password: "password123",
        role: "member"
      })
      |> MilkywayApi.Accounts.create_user()

    user
  end
end
