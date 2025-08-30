# Acmvaulty

To start your Phoenix server:

* Run `mix setup` to install and setup dependencies
* Start Phoenix endpoint with `mix phx.server` or inside IEx with `iex -S mix phx.server`

Now you can visit [`localhost:4000`](http://localhost:4000) from your browser.

Ready to run in production? Please [check our deployment guides](https://hexdocs.pm/phoenix/deployment.html).# acmvaulty API Endpoints

## Auth

### POST /api/login

Authenticate a user and return a JWT access token.

**Request Body**

``` json
{ "username": "alice", "password": "alicepass123" }
```

**Response**

``` json
{ "access_token": "eyJhbGciOi..." }
```

------------------------------------------------------------------------

## Users

### GET /api/users

Get the list of users (for sharing checklist).

**Response**

``` json
[
  { "id": "uuid-1", "username": "alice" },
  { "id": "uuid-2", "username": "bob" }
]
```

------------------------------------------------------------------------

## Files

### GET /api/files

List files accessible to the current user.

### POST /api/files/presign

Generate a presigned URL for direct upload to S3.

**Request Body**

``` json
{ "file_type": "env", "original_name": "test.env", "content_type": "text/plain" }
```

**Response**

``` json
{ "upload_url": "<s3-presigned-url>", "key": "u/<uid>/<timestamp>_test.env" }
```

### POST /api/files

Finalize file creation and save metadata.

**Request Body**

``` json
{
  "name": "Friendly name",
  "file_type": "env",
  "original_name": "test.env",
  "content_type": "text/plain",
  "size_bytes": 123,
  "checksum": "",
  "bucket_key": "u/<uid>/<timestamp>_test.env",
  "shared_with": ["uuid-2"]
}
```

**Response**

``` json
{ "id": "uuid-file", "name": "Friendly name", "file_type": "env", ... }
```

### GET /api/files/:id/download

Return a short-lived URL to download the file.

**Response**

``` json
{ "url": "<s3-presigned-url>", "expires_in": 300 }
```

### PUT /api/files/:id/name

Rename a file (owner only by default).

**Request Body**

``` json
{ "name": "New name" }
```

**Response**

``` json
{ "id": "uuid-file", "name": "New name", ... }
```

------------------------------------------------------------------------

## Errors

Common error format:

``` json
{ "error": "<reason>", "details": { ...optional } }
```

Examples: - `401 Unauthorized` - `403 {"error": "forbidden"}` -
`422 {"error": "invalid_user_ids", "invalid": ["uuid-x"]}`
