defmodule Acmvaulty.Storage.Presign do
  @moduledoc false
  alias ExAws.S3

  def put_url(bucket, key, content_type, expires_in \\ 900) do
    cfg = ExAws.Config.new(:s3)
    S3.presigned_url(cfg, :put, bucket, key,
      expires_in: expires_in,
      query_params: [{"Content-Type", content_type}]
    )
  end

  def get_url(bucket, key, expires_in \\ 300) do
    cfg = ExAws.Config.new(:s3)
    S3.presigned_url(cfg, :get, bucket, key, expires_in: expires_in)
  end
end
