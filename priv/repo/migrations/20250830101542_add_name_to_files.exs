defmodule Acmvaulty.Repo.Migrations.AddNameToFiles do
  use Ecto.Migration

  def change do
    alter table(:files) do
      add :name, :string
    end
  end
end
