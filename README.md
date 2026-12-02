# EdLink

A very thin wrapper around the [EdLink Graph API (v2)](https://ed.link/docs/api/v2.0/overview).

## Installation

Add this line to your application's Gemfile:

    $ gem 'ed_link'

And then execute:

    $ bundle install

Or install it yourself as:

    $ gem install ed_link

## Configuration
API keys must be configured in the gem setup. You can do this anywhere in your application before you make API calls using the gem.

```ruby
# config/initializers/ed_link.rb
EdLink.configure do |config|
  config.access_token = ENV['EDLINK_API_TOKEN']
end
```

The `access_token` must be a valid [integration access token](https://ed.link/docs/api/v2.0/authorization/graph) for the EdLink Graph API. The gem does not read any `ENV` variables itself, so you can load the token from wherever you like.

### Per-request tokens (multiple integrations / threads)

If your app talks to more than one integration (for example, one per school district), set the token with `EdLink::Current` instead. `EdLink::Current` is an `ActiveSupport::CurrentAttributes` class, so each thread (and each Rails request or job) gets its own value. When it's set, it takes priority over `config.access_token`.

```ruby
threads = district_tokens.map do |token|
  Thread.new do
    EdLink::Current.access_token = token
    EdLink::School.all
  end
end
results = threads.map(&:value)
```

In Rails, `EdLink::Current` is reset automatically at the end of each request and job. Outside Rails, call `EdLink::Current.reset` when you're done if threads are reused (e.g. in a thread pool).

## Usage

[Take a look at each resource](https://github.com/membean/ed_link/tree/main/lib/ed_link) to see the methods that correspond to the endpoints in the [EdLink Graph API documentation](https://ed.link/docs/api/v2.0/overview).

Successful responses (any `2xx` status) are returned as a Hash with symbolized keys. A successful response with an empty body returns `{}`.

The [EdLink Developer Guides](https://ed.link/docs/guides/v2.0/introduction) have more information that is important to review:

- [Common Error Codes](https://ed.link/docs/api/v2.0/responses/errors)
- [Expanding Results](https://ed.link/docs/guides/v2.0/features/expanding-results)
- [Filtering](https://ed.link/docs/guides/v2.0/features/filtering-results)
- [Limiting Response Fields](https://ed.link/docs/guides/v2.0/features/limiting-fields)
- [Pagination](https://ed.link/docs/guides/v2.0/features/paginated-requests)
- [Privacy](https://ed.link/docs/guides/v2.0/security/privacy)
- [Security](https://ed.link/docs/guides/v2.0/security/data-security)
- [Warnings](https://ed.link/docs/api/v2.0/responses/warnings)


Query parameters for API requests are supported, and should be included in a single hash. For example, if you want to apply query parameters to the `EdLink::School.all` method you would call it like `EdLink::School.all(params: params)`.

Note, most [pagination parameters](https://ed.link/docs/guides/v2.0/features/paginated-requests) are not currently supported as we encourage you to use the preferred way to paginate results by using the `$next` URL. However, the gem does support the `$first` pagination parameter as a means of adjusting the page size.

**Currently supported query parameters:**

```ruby 
{
  # "expand" must be a String with a specific value based on the
  # resource you are trying to expand.
  # https://ed.link/docs/guides/v2.0/features/expanding-results
  expand: 'district',
  # "fields" must be a String of comma-separated field names that you
  # want to include in the response.
  # https://ed.link/docs/guides/v2.0/features/limiting-fields
  fields: 'name, id',
  # "filter" must be a Hash with a specific structure based on the
  # resource you are accessing.
  # https://ed.link/docs/guides/v2.0/features/filtering-results
  filter: {
    name: [
      {
        operator: 'starts with',
        value: 'r'
      }
    ]
  },
  # "first" must be an Integer and will be disregarded by the API if
  # it is larger than 10,000. (Default is 100.)
  # https://ed.link/docs/guides/v2.0/features/paginated-requests
  first: 100
}
```

## Examples

```ruby
EdLink::District.all
#=> {
#     :$data=> [
#       {
#         :created_date=>"2024-04-19T01:14:38.391Z",
#         :updated_date=>"2024-04-19T01:14:38.391Z",
#         :name=>"Edlink",
#         ...,
#         :id=>"08a5422e-13f4-4c0a-ba0f-e46f547ffc53"
#       }
#     ],
#     :$request=>"d1c5f7eb-8d6c-4456-92ac-8c528d374e78"
#   }
```

```ruby 
EdLink::School.find(id: 'e8b207c7-7b80-477c-ae7b-6020de91d46f')
#=> {
#     :$data=> [
#       {
#         :created_date=>"2024-04-19T01:14:38.391Z",
#         :updated_date=>"2024-04-19T01:14:38.391Z",
#         :name=>"Edlink (District Office)",
#         ...,
#         :id=>"e8b207c7-7b80-477c-ae7b-6020de91d46f"
#       }
#     ],
#     :$request=>"e6e5a17f-cc84-46ee-91bb-9bec990444f9"
#   }
```

```ruby 
# Returns only the "name" and "id" fields for schools whose name starts
# with the letter "z":
params = {
  fields: 'name, id',
  filter: {
    name: [
      {
        operator: 'starts with',
        value: 'r'
      }
    ]
  }
}
EdLink::School.all(params: params)
#=> {
#     :$data=> [
#       {
#         :name=>"Rosen School",
#         :id=>"d905586d-4245-4223-b2ae-8d8f5b665844"
#       }
#     ],
#     :$request=>"50bcd21d-4c01-4cb3-af22-b5f65483ba6a"
#   }
```

```ruby 
# Returns only the "name" and "id" fields and expands the "district_id" field for
# a single school. (Notice that we are including the expanded field name "district")
# in the "fields" param.
params = {
  expand: 'district',
  fields: 'name, id, district'
}
EdLink::School.find(id: 'e8b207c7-7b80-477c-ae7b-6020de91d46f', params: params)
#=> {
#     :$data=> [
#       {
#         :name => "Edlink (District Office)",
#         :id => "e8b207c7-7b80-477c-ae7b-6020de91d46f"
#         :district => {
#           :created_date => "2024-04-19T01:14:38.391Z",
#           :updated_date =>"2024-04-19T01:14:38.391Z",
#           :name => "Edlink",
#           ...
#           :id => "08a5422e-13f4-4c0a-ba0f-e46f547ffc53"
#         }
#       }
#     ],
#     :$request= > "50bcd21d-4c01-4cb3-af22-b5f65483ba6a"
#   }
```

```ruby 
# Returns only 1 result per "page" and illustrates the $next key for
# pagination.
params=  {
  first: 1,
  fields: 'name, id'
}
EdLink::School.all(params: params)
#=> {
#     :$data=> [
#       {
#         :name =>  "Edlink (District Office)",
#         :id => "e8b207c7-7b80-477c-ae7b-6020de91d46f"
#       }
#     ],
#     :$next => "https://ed.link/api/v2/graph/schools?$cursor=46aef3e1-e9a7-4167-9da7-85999f34310e",
#     :$request => "904a6cc7-65ce-40b1-b400-892bf6dcd956"
#   }
```

```ruby 
# Using the $next URL to retrieve the next page of results. Pass the $next
# URL exactly as the API returned it. It must be a Graph API URL
# (https://ed.link/api/v2/graph/...) with a $cursor param, otherwise an
# ArgumentError is raised.
EdLink::School.next(
  url: 'https://ed.link/api/v2/graph/schools?$cursor=46aef3e1-e9a7-4167-9da7-85999f34310e'
)
#=> {
#     :$data: [
#       {
#         :id => "10ae266b-a974-4875-8f4e-5aa52a7af9f3",
#         :name => "Eddie Lynx",
#         ...
#       }
#    ],
#    :$next => "https://ed.link/api/v2/graph/schools?$cursor=48f1e496-e5b2-436d-a57d-df2451fa5f34",
#    :$request => "18be1073-549e-462b-ad8d-1049216931bb"
#  }

# You can also pass the "first" parameter to the #next method to limit the page size of the results
# (Even though Edlink says that these params are ignored.)
EdLink::School.next(
  url: 'https://ed.link/api/v2/graph/schools?$cursor=46aef3e1-e9a7-4167-9da7-85999f34310e',
  params: { first: 1 }
)
#=> {
#     "$data": [
#       {
#         "id": "10ae266b-a974-4875-8f4e-5aa52a7af9f3",
#         "name": "Eddie Lynx",
#         ...
#       }
#     ],
#     "$next": "https://ed.link/api/v2/graph/schools?$cursor=36a20105-d87a-4a75-8dbb-43dd227b12b3",
#     "$request": "7d3901b7-9d36-4037-bcb5-6766eb6e35d0",
#     "$warnings": [
#       {
#         "code": "PAGING_IGNORED",
#         "message": "Use of the $cursor parameter overrides any provided $first, $last, $before, or $after parameters."
#       }
#     ]
#   }
```

```ruby 
# Errors
school = EdLink::School.find(id: 'e8b207c7')
#=> EdLink::BadRequestError: A valid v4 or v5 UUID or Alias is expected for parameter 'school_id'. (1/1 errors)

begin
  school = EdLink::School.find(id: 'e8b207c7')
rescue EdLink::BadRequestError => error
  # Show the array of errors that came back from the API
  # (only the first error is shown in the exception messege)
  puts error.errors
  # Show the response headers from the API
  # (Edlink will probably add rate limiting/throttling in the future)
  puts error.headers 
end

# Error responses that aren't JSON (e.g. an HTML page from a proxy during
# an outage) still raise the matching EdLink error, with the HTTP status
# as the message:
#=> EdLink::BadGatewayError: HTTP 502 (1/1 errors)

# Rescue a whole group of errors. 5xx errors are usually worth retrying;
# 4xx errors mean the request needs to change.
begin
  EdLink::School.all
rescue EdLink::ServerError => error
  # retry later
rescue EdLink::ClientError => error
  # fix the request
end
```

| HTTP status | Exception | Group |
|---|---|---|
| 400 | `EdLink::BadRequestError` | `EdLink::ClientError` |
| 401 | `EdLink::UnauthorizedError` | `EdLink::ClientError` |
| 403 | `EdLink::PermissionError` | `EdLink::ClientError` |
| 404 | `EdLink::NotFoundError` | `EdLink::ClientError` |
| 429 | `EdLink::RateLimitReachedError` | `EdLink::ClientError` |
| Any other 4xx | `EdLink::ClientError` | — |
| 500 | `EdLink::InternalServerError` | `EdLink::ServerError` |
| 502 | `EdLink::BadGatewayError` | `EdLink::ServerError` |
| 503 | `EdLink::ServiceUnavailableError` | `EdLink::ServerError` |
| 504 | `EdLink::GatewayTimeoutError` | `EdLink::ServerError` |
| Any other 5xx | `EdLink::ServerError` | — |
| Anything else | `EdLink::EdLinkError` | — |

`ClientError` and `ServerError` both inherit from `EdLink::EdLinkError`, so `rescue EdLink::EdLinkError` catches every API error. `EdLink::ConfigurationError` (raised when no access token is set) is separate, because no request was made. Note that EdLink reports invalid or expired tokens as a `400` (codes `INVALID_TOKEN` / `EXPIRED_TOKEN`), so they raise `BadRequestError`. Check `error.errors` for the code.

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `bundle exec rake spec` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/membean/ed_link.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
