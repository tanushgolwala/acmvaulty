defmodule Acmvaulty.Repo.Migrations.CreateUsersFilesPermissions do
  use Ecto.Migration

  def change do
    execute "CREATE EXTENSION IF NOT EXISTS \"uuid-ossp\""
    execute "CREATE EXTENSION IF NOT EXISTS citext"

    create table(:users, primary_key: false) do
      add :id, :uuid, primary_key: true, default: fragment("uuid_generate_v4()")
      add :username, :citext, null: false
      add :password_hash, :string, null: false
      timestamps()
    end

    create unique_index(:users, [:username])

    create table(:files, primary_key: false) do
      add :id, :uuid, primary_key: true, default: fragment("uuid_generate_v4()")
      add :owner_id, references(:users, type: :uuid, on_delete: :delete_all), null: false
      add :file_type, :string, null: false
      add :bucket_key, :string, null: false
      add :original_name, :string, null: false
      add :content_type, :string
      add :size_bytes, :bigint
      add :checksum, :string
      add :encrypted_at_rest, :boolean, default: true, null: false
      timestamps()
    end

    create index(:files, [:owner_id])
    create constraint(:files, :file_type_allowed,
      check: "file_type IN ('creds','env','keystore','others')"
    )

    create table(:file_permissions, primary_key: false) do
      add :file_id, references(:files, type: :uuid, on_delete: :delete_all), null: false
      add :user_id, references(:users, type: :uuid, on_delete: :delete_all), null: false
      add :can_read, :boolean, default: true, null: false
      add :can_write, :boolean, default: false, null: false
      timestamps(updated_at: false)
    end

    create unique_index(:file_permissions, [:file_id, :user_id])
  end
end
