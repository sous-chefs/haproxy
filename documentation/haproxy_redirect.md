# haproxy_redirect

Declare an HTTP frontend before adding a redirect. With no target the rule
moves plain HTTP traffic to HTTPS and skips TLS connections. Restrict incoming
Host values to the names you serve when using a scheme redirect.

```ruby
haproxy_frontend 'web' do
  mode 'http'
  acl ['legacy hdr(host) -i old.example.com', 'docs path /docs']
end

haproxy_redirect 'canonical host' do
  frontend 'web'
  prefix 'https://www.example.com'
  if_acl 'legacy'
  code 308
end

haproxy_redirect 'documentation' do
  frontend 'web'
  location '/manual'
  if_acl 'docs'
  code 302
end

haproxy_redirect 'upgrade' do
  frontend 'web'
end
```

A `prefix` starts with an HTTP or HTTPS origin and preserves the requested
path. A `location` is a fixed HTTP or HTTPS URL or an absolute path. Pick one
target per rule. `code` defaults to 301 and also accepts 302, 303, 307 and 308.
Use `if_acl` to match an existing named ACL. Ensure the target does not
match the same redirect, to avoid loops.

The frontend and resource name identify a rule for `action :delete`.
See [HTTP policy ordering](haproxy_rate_limit.md#ordering-and-removal).
