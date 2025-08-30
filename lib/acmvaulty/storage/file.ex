defmodule Acmvaulty.Storage.File do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @types [:creds, :env, :keystore, :others]

  schema "files" do
    field :name, :string                      # <— NEW
    field :file_type, Ecto.Enum, values: @types
    field :bucket_key, :string
    field :original_name, :string
    field :content_type, :string
    field :size_bytes, :integer
    field :checksum, :string
    field :encrypted_at_rest, :boolean, default: true

    belongs_to :owner, Acmvaulty.Accounts.User, type: :binary_id
    has_many :permissions, Acmvaulty.Storage.FilePermission, foreign_key: :file_id

    timestamps()
  end

  def create_changeset(file, attrs) do
    file
    |> cast(attrs, [:name, :file_type, :bucket_key, :original_name, :content_type, :size_bytes, :checksum, :owner_id])
    |> validate_required([:file_type, :bucket_key, :original_name, :owner_id])
    |> validate_length(:name, max: 128)
  end

  def rename_changeset(file, attrs) do
    file
    |> cast(attrs, [:name])
    |> validate_required([:name])
    |> validate_length(:name, min: 1, max: 128)
  end
end
