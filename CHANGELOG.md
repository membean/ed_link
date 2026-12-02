## [Unreleased]

## [0.2.0] - 2026-12-02

### Breaking changes

- Require Ruby 3.2 or newer (was 3.0). Ruby 3.0 and 3.1 are end-of-life, and the locked dependencies (Bundler 4, multi_xml 0.9) already need 3.2.

### Other changes

- Run the specs on GitHub Actions for every pull request and push to `main`, on Ruby 3.2, 3.3 and 3.4.

## [0.1.0] - 2026-12-02

### Breaking changes

- API errors are now grouped under `EdLink::ClientError` (4xx) and `EdLink::ServerError` (5xx), both subclasses of `EdLink::EdLinkError`.
- 502, 503 and 504 now raise `BadGatewayError`, `ServiceUnavailableError` and `GatewayTimeoutError` (all `ServerError`s) instead of `InternalServerError`.
- 4xx statuses without their own class (e.g. 409, 413, 422) now raise `ClientError` instead of `InternalServerError`. Other 5xx statuses raise `ServerError`.
- `EdLink::Base.parse_errors` has been removed. Use `EdLink.error_class_for(status)` instead.
- Resource methods now raise an `ArgumentError` for a blank ID (`nil`, `""` or whitespace). Before, `find(id: nil)` silently requested the list endpoint.

### Fixes

- Resource IDs are now URL-escaped in request paths, so characters like `/`, `?` or `#` in an ID can't change which endpoint or query is requested.
- The error message no longer raises `NoMethodError` when the API returns an empty `$errors` array, and it uses the message from a single `$error` hash.

## [0.0.8] - 2026-12-01

- Fix `next` dropping the `$cursor` param, which made every call return the first page again.
- Fix concurrent requests sending each other's access tokens. The token is now sent per request instead of being written to HTTParty's shared class-level headers.
- Treat any 2xx response as success, and return `{}` for an empty body (e.g. 204).
- Raise the matching `EdLink::` error for non-JSON error bodies (e.g. an HTML 502 page) instead of `JSON::ParserError`.
- `next` raises an `ArgumentError` for URLs outside the Graph API base URI, ignores extra query params in the `$next` URL, and no longer mutates the params hash passed in.
- Require httparty >= 0.24 to resolve security advisories (SSRF/API key leakage via absolute URLs, string casting, multipart tampering).

## [0.0.1] - 2024-04-23

- Initial release
