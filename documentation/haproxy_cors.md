# haproxy_cors

Manage cross-origin response headers and preflight requests on a declared
HTTP frontend running HAProxy 2.2 or newer.

```ruby
haproxy_frontend 'api' do
  mode 'http'
  default_backend 'app'
end

haproxy_cors 'web clients' do
  frontend 'api'
  origins ['https://app.example.org', 'https://admin.example.org']
  allow_methods %w(GET POST PUT)
  allow_headers %w(Content-Type X-Request-ID)
  allow_credentials true
  max_age 600
end
```

- `origins` requires an array of exact HTTP or HTTPS origins, including
  non-default ports. Wildcards and paths are rejected.
- `allow_methods` defaults to GET, HEAD and POST.
- `allow_headers` defaults to an empty list. The preflight response omits the
  Access-Control-Allow-Headers header when the list is empty.
- `allow_credentials` defaults to false. Enable only for trusted origins.
- `max_age` defaults to 600 seconds.

Declare one CORS policy per frontend. The rule responds to matching preflight
requests with HTTP 204. It adds Vary: Origin, replaces upstream origin and
credential headers, and grants access only for a single matching Origin header.
CORS controls browser access to responses. Apply authentication and request
authorisation separately.

See [HTTP policy ordering and removal](haproxy_rate_limit.md#ordering-and-removal).
Use the same frontend and name with `action :delete` to remove the policy.

The `http-policies` Kitchen suite exercises this resource alongside rate limits,
redirects and maintenance responses.

```sh
KITCHEN_LOCAL_YAML=kitchen.dokken.yml kitchen test http-policies-debian-12
```
