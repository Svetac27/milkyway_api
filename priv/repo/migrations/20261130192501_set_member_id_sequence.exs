defmodule MilkywayApi.Repo.Migrations.SetMemberIdSequence do
  use Ecto.Migration

  def change do
    # Delete any existing members with invalid IDs (like id=1)
    execute(
      "DELETE FROM members WHERE id < 20000000",
      "SELECT 1"
    )
    
    # Set the sequence to start at 20000001
    # This ensures the next auto-generated ID will be 20000001
    execute(
      "SELECT setval(pg_get_serial_sequence('members', 'id'), 20000000)",
      "SELECT 1"
    )
  end
end
