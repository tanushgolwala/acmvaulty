defmodule AcmvaultyWeb.AuthPipeline do
  use Guardian.Plug.Pipeline,
    otp_app: :acmvaulty,
    module: Acmvaulty.Auth.Guardian,
    error_handler: AcmvaultyWeb.AuthErrorHandler

  plug Guardian.Plug.VerifyHeader, realm: "Bearer"
  plug Guardian.Plug.LoadResource, allow_blank: false
end

defmodule AcmvaultyWeb.AuthErrorHandler do
  import Plug.Conn
  def auth_error(conn, {_type, _reason}, _opts) do
    conn
    |> put_resp_content_type("application/json")
    |> send_resp(401, ~s({"error":"unauthorized"}))
  end
end
