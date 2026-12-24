# haproxy_rate_limit

Limit traffic on an HTTP frontend by source address or requested host.
Declare the frontend first. Use HAProxy 2.2 or later for these HTTP policies.

```ruby
haproxy_frontend 'edge' do
  mode 'http'
  bind '127.0.0.1:8080'
  default_backend 'api'
end

haproxy_rate_limit 'api' do
  frontend 'edge'
  requests 100
  period '10s'
  key :source_ip
  response_code 429
end
```

`requests` is a positive count. HAProxy tracks the request rate over `period`
(default `10s`, units `ms`, `s`, `m` or `h`). It rejects traffic over the
threshold with `response_code` (429 by default, also 403 or 503).

The default `:source_ip` key uses the connection source, including IPv6.
Use `:host` to share a quota by lowercased Host header, including its port.
Only use that setting on frontends that restrict incoming Host names.

This resource owns the frontend's stick table and counter slot 0. Reserve both
for this resource and use a single limit per frontend. `table_size` defaults
to `100k`. Entries expire after one period of inactivity.

## Ordering and removal

Named HTTP policies run in declaration order before the frontend's raw
`http_request` and `use_backend` rules. Repeating a name for the same policy
type replaces its directives in place. Set `config_file` to the same value on
both resources if your frontend uses a custom configuration file.

Omit a policy from the recipe to remove it on the next render, or use
`action :delete` to remove it from the current configuration before rendering.

```ruby
haproxy_rate_limit 'api' do
  frontend 'edge'
  action :delete
end
```
