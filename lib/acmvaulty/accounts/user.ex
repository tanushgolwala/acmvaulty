defmodule Acmvaulty.Accounts.User do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @derive {Jason.Encoder, only: [:id, :username]}
  schema "users" do
    field :username, :string
    field :password, :string, virtual: true
    field :password_hash, :string
    timestamps()
  end

  def login_changeset(user, attrs) do
    user
    |> cast(attrs, [:username, :password])
    |> validate_required([:username, :password])
  end

  # For seeding/admin only:
  def put_password_hash(changeset) do
    if pwd = get_change(changeset, :password) do
      change(changeset, password_hash: Argon2.hash_pwd_salt(pwd))
    else
      changeset
    end
  end
end
