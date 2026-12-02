## [Unreleased]

## [0.0.8] - 2026-12-01

- Fix `next` dropping the `$cursor` param, which made every call return the first page again.
- Fix concurrent requests sending each other's access tokens. The token is now sent per request instead of being written to HTTParty's shared class-level headers.
- Treat any 2xx response as success, and return `{}` for an empty body (e.g. 204).
- Raise the matching `EdLink::` error for non-JSON error bodies (e.g. an HTML 502 page) instead of `JSON::ParserError`.
- `next` raises an `ArgumentError` for URLs outside the Graph API base URI, ignores extra query params in the `$next` URL, and no longer mutates the params hash passed in.
- Require httparty >= 0.24 to resolve security advisories (SSRF/API key leakage via absolute URLs, string casting, multipart tampering).

## [0.0.1] - 2024-04-23

- Initial release
