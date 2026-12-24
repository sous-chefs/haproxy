# haproxy_server_state

Preserve backend server state across reloads triggered by `haproxy_service`.
Declare this resource after the global and defaults sections, before requesting
a reload. Use the same `config_file` on each resource.

```ruby
haproxy_config_global 'global'
haproxy_config_defaults 'defaults'

haproxy_runtime_socket '/run/haproxy-ops.sock' do
  user 'root'
  level 'operator'
end

haproxy_server_state '/run/haproxy-servers.state' do
  socket_path '/run/haproxy-ops.sock'
end

# Request this action when a running instance needs reloading.
haproxy_service 'haproxy' do
  action :reload
end
```

The name is the absolute `state_file` path. Use an existing trusted parent
directory. The default `socket_path` is `/var/run/haproxy.sock`. The running
instance must already have a socket that accepts `show servers state`.

The resource emits `server-state-file` and `load-server-state-from-file global`.
A managed reload first captures the state to a root-only file using an atomic
update. A failed socket read or malformed response stops the reload. Start,
restart, and external service commands do not capture state. HAProxy reads the
most recent snapshot on startup, so use a volatile directory such as `/run` if
state should expire on reboot.

Use `action :save` to capture the current state explicitly. This action waits up
to five seconds for the runtime socket. The optional `reload_unit` property
names a systemd unit to reload after saving. For config preflight checks,
prefer the `haproxy_service` action shown above.

Use `action :delete` to remove the directives. Existing snapshots are retained.
