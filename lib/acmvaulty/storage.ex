defmodule Acmvaulty.Storage do

  import Ecto.Query
  alias Acmvaulty.Repo
  alias Acmvaulty.Accounts.User
  alias Acmvaulty.Storage.{File, FilePermission}

  defp normalize_uuid(id) do
    case Ecto.UUID.cast(id) do
      {:ok, uuid} -> uuid
      :error -> id
    end
  end

@doc """
  Returns files the user can read (owned OR shared).
  Binding-safe and composable.
  """
  def list_files_user_can_read(user_id) do
    uid = normalize_uuid(user_id)

    base =
      from f in File, as: :file,
        where:
          f.owner_id == ^uid or
            exists(shared_readable(uid))

    Repo.all(from b in base, order_by: [desc: b.inserted_at])
  end

  @doc """
  Ensures the user can read the given file (owner or shared with can_read).
  Returns `:ok` or `{:error, :forbidden}`.
  """
  def ensure_can_read!(file_id, user_id) do
    fid = normalize_uuid(file_id)
    uid = normalize_uuid(user_id)

    q =
      from f in File, as: :file,
        where:
          f.id == ^fid and (
            f.owner_id == ^uid or
              exists(shared_readable(uid))
          )

    case Repo.one(q) do
      nil -> {:error, :forbidden}
      _ -> :ok
    end
  end

  @doc """
  Creates a File and inserts share permissions.

  Returns:
    {:ok, %File{}} |
    {:error, {:invalid_user_ids, [bad_ids...]}} |
    {:error, term()}
  """
  def create_file!(attrs, shared_user_ids) when is_list(shared_user_ids) do
    Repo.transaction(fn ->
      file =
        %File{}
        |> File.create_changeset(attrs)
        |> Repo.insert!()

      {valid_ids, invalid_ids} = validate_user_ids(shared_user_ids)

      if invalid_ids != [] do
        Repo.rollback({:invalid_user_ids, invalid_ids})
      end

      now = NaiveDateTime.utc_now() |> NaiveDateTime.truncate(:second)

      perms =
        valid_ids
        |> Enum.uniq()
        |> Enum.reject(&(&1 == file.owner_id)) # do not create a share entry for the owner
        |> Enum.map(fn uid ->
          %{
            file_id: file.id,
            user_id: uid,
            can_read: true,
            can_write: false,
            inserted_at: now
          }
        end)

      if perms != [] do
        Repo.insert_all(FilePermission, perms, on_conflict: :nothing)
      end

      {:ok, file}
    end)
    |> case do
      {:ok, {:ok, file}} -> {:ok, file}
      {:error, {:invalid_user_ids, bad}} -> {:error, {:invalid_user_ids, bad}}
      {:error, other} -> {:error, other}
    end
  end

  @doc """
  Overwrites all permissions for a file with the provided list.

  `entries` should be a list of maps:
    [%{user_id: uuid, can_read: boolean, can_write: boolean}, ...]

  Returns `:ok` or `{:error, {:invalid_user_ids, bad}} | {:error, term}`.
  """
  def update_permissions(file_id, entries) when is_list(entries) do
    fid = normalize_uuid(file_id)

    Repo.transaction(fn ->
      ids =
        entries
        |> Enum.map(& &1.user_id)
        |> Enum.reject(&is_nil/1)

      {valid_ids, invalid_ids} = validate_user_ids(ids)

      if invalid_ids != [] do
        Repo.rollback({:invalid_user_ids, invalid_ids})
      end

      Repo.delete_all(from p in FilePermission, where: p.file_id == ^fid)

      now = NaiveDateTime.utc_now() |> NaiveDateTime.truncate(:second)

      perms =
        entries
        |> Enum.filter(&(&1.user_id in valid_ids))
        |> Enum.map(fn %{user_id: uid, can_read: r, can_write: w} ->
          %{
            file_id: fid,
            user_id: uid,
            can_read: !!r,
            can_write: !!w,
            inserted_at: now
          }
        end)

      if perms != [] do
        Repo.insert_all(FilePermission, perms, on_conflict: :nothing)
      end

      :ok
    end)
    |> case do
      {:ok, :ok} -> :ok
      {:error, {:invalid_user_ids, bad}} -> {:error, {:invalid_user_ids, bad}}
      {:error, other} -> {:error, other}
    end
  end

  @doc """
  Rename a file. Currently only the OWNER can rename.

  Change `owner_only?` to `false` if you want to allow users with `can_write` too.
  """
  def rename_file(file_id, user_id, new_name) when is_binary(new_name) do
    fid = normalize_uuid(file_id)
    uid = normalize_uuid(user_id)
    owner_only? = true

    case Repo.get(File, fid) do
      nil ->
        {:error, :not_found}

      %File{} = file ->
        cond do
          uid == file.owner_id ->
            file |> File.rename_changeset(%{name: new_name}) |> Repo.update()

          not owner_only? and has_write_access?(fid, uid) ->
            file |> File.rename_changeset(%{name: new_name}) |> Repo.update()

          true ->
            {:error, :forbidden}
        end
    end
  end

  defp shared_readable(uid) do
    from p in FilePermission,
      where:
        p.file_id == parent_as(:file).id and
        p.user_id == ^uid and
        p.can_read == true,
      select: 1
  end

  defp validate_user_ids(ids) do
    normalized =
      ids
      |> Enum.uniq()
      |> Enum.map(fn id ->
        case Ecto.UUID.cast(id) do
          {:ok, uuid} -> uuid
          :error -> :invalid
        end
      end)

    cast_valid = Enum.reject(normalized, &(&1 == :invalid))

    existing_ids =
      if cast_valid == [] do
        []
      else
        Repo.all(from u in User, where: u.id in ^cast_valid, select: u.id)
      end

    invalid_ids =
      ids
      |> Enum.uniq()
      |> Enum.reject(fn id ->
        case Ecto.UUID.cast(id) do
          {:ok, uuid} -> uuid in existing_ids
          :error -> false
        end
      end)

    {existing_ids, invalid_ids}
  end

  defp has_write_access?(file_id, user_id) do
    Repo.exists?(
      from p in FilePermission,
        where: p.file_id == ^file_id and p.user_id == ^user_id and p.can_write == true
    )
  end
end
