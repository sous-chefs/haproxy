# haproxy_traffic_switch

Route new requests to a named backend without reloading HAProxy. Requests
already in flight can finish. Each node switches on its next Chef converge.
Keep the previous backend running until every node has switched and its
remaining connections have drained. Chef does not force connections closed.

## Prepare the running configuration

After installing HAProxy, seed a dedicated map with one entry. Choose an
initial backend that can already serve traffic. Use `:create_if_missing` so
later converges preserve the selection. Give the switch exclusive ownership
of this map and keep both parent directories under root control.

```ruby
file '/etc/haproxy/payments.map' do
  owner 'root'
  group 'haproxy'
  mode '0640'
  content "active blue\n"
  action :create_if_missing
end

haproxy_config_global 'global'
haproxy_config_defaults 'defaults' do
  option %w(httplog redispatch)
end

haproxy_runtime_socket '/run/payments-admin.sock' do
  user 'root'
  group 'root'
  mode '0600'
  level 'admin'
end

haproxy_frontend 'payments' do
  bind '127.0.0.1:8080'
  mode 'http'
  use_backend ['%[str(active),map(/etc/haproxy/payments.map)]']
end

haproxy_backend 'blue' do
  mode 'http'
  server 'app1 127.0.0.1:8081 check'
end

haproxy_backend 'green' do
  mode 'http'
  server 'app2 127.0.0.1:8082 check'
end
```

Start or reload HAProxy with this configuration before enabling the switch.
The cookbook renders its configuration template at the end of the run, so
allow the initial configuration converge to finish first.

## Choose the target from a node attribute

Set `node['payments']['active_backend']` to `green` to promote green or
`blue` to roll back. The default and only action is `:switch`. Keep the
list of allowed backend names independent of the source of the target.

```ruby
haproxy_traffic_switch 'payments' do
  map_path '/etc/haproxy/payments.map'
  socket_path '/run/payments-admin.sock'
  backends %w(blue green)
  target lazy { node['payments']&.fetch('active_backend') || raise('Missing payments target') }
end
```

## Choose the target from metadata

On Google Compute Engine, set a shared
[project metadata](https://cloud.google.com/compute/docs/metadata/predefined-metadata-keys)
attribute named `payments_backend`. With the [Ohai GCE plugin](https://github.com/chef/ohai/blob/main/lib/ohai/plugins/gce.rb)
enabled, replace just the `target` line above. Ohai collects the value at
the start of each run.

```ruby
target lazy { node['gce']&.dig('project', 'attributes', 'payments_backend') || raise('Missing payments metadata') }
```

Both examples stop on missing input. For other providers, use a wrapper
cookbook helper that returns a backend name or raises if the lookup fails.

## Switching and recovery

The switch checks the target against `backends` and requires at least one
server reporting `UP` with positive weight and a successful health check
(`L4OK`, `L6OK` or `L7OK`) before promotion. A matching on-disk
and live selection needs no update. The resource persists the selection for
reloads and updates the live `active` entry via the
[Runtime API](https://www.haproxy.com/documentation/haproxy-runtime-api/reference/set-map/).
If the live update fails, rollback is best effort. Check both the file and
the live map before reloading after a failed switch.
