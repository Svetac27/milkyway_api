defmodule MilkywayApi.Repo.Migrations.AddActiveAndImageToProducts do
  use Ecto.Migration

  def up do
    alter table(:products) do
      add_if_not_exists :active, :boolean, default: true
      add_if_not_exists :image, :text
    end
  end

  def down do
    raise "Cannot safely reverse: these columns may have existed before this migration"
  end
end
