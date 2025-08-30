defmodule Acmvaulty.Storage.FilePermission do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key false
  schema "file_permissions" do
    field :can_read, :boolean, default: true
    field :can_write, :boolean, default: false
    belongs_to :file, Acmvaulty.Storage.File, type: :binary_id
    belongs_to :user, Acmvaulty.Accounts.User, type: :binary_id
    timestamps(updated_at: false)
  end

  def changeset(fp, attrs) do
    fp
    |> cast(attrs, [:file_id, :user_id, :can_read, :can_write])
    |> validate_required([:file_id, :user_id])
    |> unique_constraint([:file_id, :user_id])
  end
end
