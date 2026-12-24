# haproxy_maintenance

Serve HTTP 503 during a maintenance window. `retry_after` sets the Retry-After
header in seconds and defaults to 60. `bypass_acl` optionally names an existing
ACL. Requests matching that ACL continue through normal frontend routing.

```ruby
haproxy_frontend 'web' do
  mode 'http'
  acl ['probe path /health']
  default_backend 'app'
end

haproxy_maintenance 'upgrade' do
  frontend 'web'
  retry_after 120
  bypass_acl 'probe'
end
```

Requires HAProxy 2.2 or newer. Place this resource before redirects if
maintenance takes priority. To remove the response, omit the resource from the
recipe or declare the same name and frontend with `action :delete`.
See [HTTP policy ordering](haproxy_rate_limit.md#ordering-and-removal).
