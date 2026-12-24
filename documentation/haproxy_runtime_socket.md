# haproxy_runtime_socket

Add a local HAProxy Runtime API socket to an existing global section. Declare
`haproxy_config_global` first and ensure the socket directory exists at service
startup. HAProxy creates the socket when it starts or reloads.

```ruby
haproxy_config_global 'global'

haproxy_runtime_socket '/run/haproxy-ops.sock' do
  user 'root'
  group 'operators'
  mode '0660'
  level 'operator'
end
```

The resource name sets `socket_path`. Use an absolute UNIX socket path.
The default owner and group are `haproxy`, mode is `0600`, and access level is
`user`. Grant `operator` or `admin` only to trusted accounts.

The last declaration for a path wins. A matching socket configured through
`stats` is shadowed until the runtime socket declaration is removed. Other
stats settings are preserved. Use `action :delete` to remove the declaration
without unlinking a live socket.
