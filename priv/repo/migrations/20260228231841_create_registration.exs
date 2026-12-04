defmodule MilkywayApi.Repo.Migrations.CreateRegistration do
  use Ecto.Migration

  def change do
    create table(:registrator) do
      add :product_id, references(:products, on_delete: :delete_all), null: false
      add :member_id, references(:users, on_delete: :delete_all), null: false
      add :type, :string, null: false
      add :closed, :boolean, default: false, null: false
      add :inserted_at, :utc_datetime, null: false
      add :updated_at, :utc_datetime, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:registrator, [:product_id])
    create index(:registrator, [:member_id])
    create unique_index(:registrator, [:product_id, :member_id])
    create index(:registrator, [:type])
    create index(:registrator, [:closed])
    create index(:registrator, [:inserted_at])
    create index(:registrator, [:updated_at])
  end
end
