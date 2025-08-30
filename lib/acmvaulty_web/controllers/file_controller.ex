defmodule AcmvaultyWeb.FileController do
  use AcmvaultyWeb, :controller

  alias Acmvaulty.{Repo}
  alias Acmvaulty.Storage
  alias Acmvaulty.Storage.{File, Presign}
  alias Acmvaulty.Auth.Guardian, as: G

  @allowed_types ~w(creds env keystore others)

  ## GET /api/files
  def index(conn, _params) do
    user  = G.Plug.current_resource(conn)
    files = Storage.list_files_user_can_read(user.id)
    json(conn, Enum.map(files, &serialize/1))
  end

  ## POST /api/files/presign
  ## Body: { "file_type": "...", "original_name": "...", "content_type": "..." }
  def presign_upload(conn, %{
        "file_type" => type,
        "original_name" => name,
        "content_type" => ct
      }) do
    user   = G.Plug.current_resource(conn)
    bucket = storage_bucket!()

    with true <- type in @allowed_types or {:error, :bad_type},
         true <- is_binary(ct) and ct != "" or {:error, :bad_ct} do
      safe_name = sanitize_original_name(name)
      key = "u/#{user.id}/#{System.system_time(:millisecond)}_#{safe_name}"

      case Presign.put_url(bucket, key, ct) do
        {:ok, url} -> json(conn, %{upload_url: url, key: key})
        _ -> conn |> put_status(500) |> json(%{error: "presign_failed"})
      end
    else
      {:error, :bad_type} ->
        conn |> put_status(422) |> json(%{error: "invalid_file_type", allowed: @allowed_types})
      {:error, :bad_ct} ->
        conn |> put_status(422) |> json(%{error: "content_type_required"})
    end
  end

  ## POST /api/files
  ## Body: {
  ##   "name": "Friendly name",
  ##   "file_type":"env","original_name":"a.env","content_type":"text/plain",
  ##   "size_bytes":123,"checksum":"...","bucket_key":"u/<id>/...","shared_with":["uuid",...]
  ## }
  def create(conn, params) do
    user = G.Plug.current_resource(conn)

    case validate_create_params(params, user.id) do
      {:ok, attrs, shared} ->
        case Storage.create_file!(attrs, shared) do
          {:ok, file}    -> conn |> put_status(201) |> json(serialize(file))
          {:error, why}  -> conn |> put_status(422) |> json(%{error: inspect(why)})
        end

      {:error, reason, details} ->
        conn |> put_status(422) |> json(%{error: reason, details: details})
    end
  end

  ## PUT /api/files/:id/name
  ## Body: { "name": "New friendly name" }
  def rename(conn, %{"id" => id, "name" => new_name}) do
    user = G.Plug.current_resource(conn)

    case Storage.rename_file(id, user.id, String.trim(new_name || "")) do
      {:ok, file}           -> json(conn, serialize(file))
      {:error, :forbidden}  -> conn |> put_status(403) |> json(%{error: "forbidden"})
      {:error, :not_found}  -> send_resp(conn, 404, "")
      {:error, changeset}   -> conn |> put_status(422) |> json(%{errors: Ecto.Changeset.traverse_errors(changeset, & &1)})
    end
  end

  ## GET /api/files/:id/download
  def download(conn, %{"id" => id}) do
    user   = G.Plug.current_resource(conn)
    bucket = storage_bucket!()

    with :ok <- Storage.ensure_can_read!(id, user.id),
         %File{} = file <- Repo.get(File, id),
         {:ok, url} <- Presign.get_url(bucket, file.bucket_key)
    do
      json(conn, %{url: url, expires_in: 300})
    else
      {:error, :forbidden} -> conn |> put_status(403) |> json(%{error: "forbidden"})
      _ -> send_resp(conn, 404, "")
    end
  end
  defp storage_bucket! do
    System.get_env("FILES_BUCKET") ||
      case Application.get_env(:acmvaulty, :storage) do
        %{} = m ->
          case m[:bucket] do
            b when is_binary(b) and b != "" -> b
            _ -> raise_missing_storage!()
          end

        kw when is_list(kw) ->
          case Keyword.get(kw, :bucket) do
            b when is_binary(b) and b != "" -> b
            _ -> raise_missing_storage!()
          end

        _ ->
          raise_missing_storage!()
      end
  end

  defp raise_missing_storage! do
    raise ArgumentError, """
    :storage config missing or invalid. Set it in config/config.exs (dev/test) or config/runtime.exs (prod),
    or export FILES_BUCKET. Examples:

        # config/config.exs
        config :acmvaulty, :storage,
          bucket: System.get_env("FILES_BUCKET") || "acmvaulty-dev",
          host: System.get_env("S3_HOST")

        # OR map form
        config :acmvaulty, :storage, %{bucket: System.get_env("FILES_BUCKET") || "acmvaulty-dev", host: System.get_env("S3_HOST")}

        # shell
        export FILES_BUCKET="acmvaulty-dev"
    """
  end

  defp sanitize_original_name(nil), do: "upload"
  defp sanitize_original_name(name) when is_binary(name) do
    name
    |> String.replace(~r{[\\/]+}, "_")  # no path separators
    |> String.replace(~r{[^a-zA-Z0-9._-]+}, "_")
    |> String.trim_leading("_")
    |> case do
      "" -> "upload"
      s  -> s
    end
  end

  defp validate_create_params(params, owner_id) do
    type = params["file_type"]
    cond do
      type not in @allowed_types ->
        {:error, "invalid_file_type", %{allowed: @allowed_types}}

      not is_binary(params["bucket_key"]) or params["bucket_key"] == "" ->
        {:error, "bucket_key_required", %{}}

      not String.starts_with?(params["bucket_key"], "u/#{owner_id}/") ->
        {:error, "bucket_key_must_match_owner_prefix", %{expected_prefix: "u/#{owner_id}/"}}

      true ->
        attrs =
          params
          |> Map.take(~w(name file_type original_name content_type size_bytes checksum bucket_key))
          |> Map.put("owner_id", owner_id)

        shared = Map.get(params, "shared_with", [])
        {:ok, attrs, shared}
    end
  end

  defp serialize(%File{} = f) do
    %{
      id: f.id,
      name: f.name || f.original_name,
      file_type: f.file_type,
      original_name: f.original_name,
      content_type: f.content_type,
      size_bytes: f.size_bytes,
      owner_id: f.owner_id,
      inserted_at: f.inserted_at
    }
  end
end
