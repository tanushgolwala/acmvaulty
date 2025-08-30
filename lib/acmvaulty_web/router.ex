defmodule AcmvaultyWeb.Router do
  use AcmvaultyWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :auth do
    plug AcmvaultyWeb.AuthPipeline
  end

  scope "/api", AcmvaultyWeb do
    pipe_through :api
    post "/login", AuthController, :login
    get  "/users", UserController, :index
  end

  scope "/api", AcmvaultyWeb do
    pipe_through [:api, :auth]
    get  "/files",                 FileController, :index
    post "/files/presign",         FileController, :presign_upload
    post "/files",                 FileController, :create
    get  "/files/:id/download",    FileController, :download
    put "/files/:id/name",         FileController, :rename

  end
end
