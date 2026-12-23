# haproxy_frontend

[Back To Resource List](https://github.com/sous-chefs/haproxy#resources)

Frontend describes a set of listening sockets accepting client connections.

Introduced: v4.0.0

## Actions

* `:create`
* `:delete`

## Properties

This resource also uses the following partial resources:

* [_config_file](partial_config_file.md)
* [_extra_options](partial_extra_options.md)

| Name              | Type                | Default      | Description                                                              | Allowed Values             |
| ----------------- | ------------------- | ------------ | ------------------------------------------------------------------------ | -------------------------- |
| `bind`            | Array, Hash, String | `0.0.0.0:80` | String - sets as given. Hash joins with a space                          |                            |
| `mode`            | String              | None         | Set the running mode or protocol of the instance                         | `http`, `tcp`              |
| `maxconn`         | Integer             | None         | Sets the maximum per-process number of concurrent connections            |                            |
| `default_backend` | String              | None         | Specify the backend to use when no "use_backend" rule has been matched   |                            |
| `use_backend`     | Array               | None         | Switch to a specific backend if/unless an ACL-based condition is matched |                            |
| `acl`             | Array               | None         | Access control list items                                                | Allowed HAProxy acl values |
| `option`          | Array               | None         | Array of HAProxy `option` directives                                     |                            |
| `stats`           | Hash                | None         | Enable stats with various options                                        |                            |

Supply `bind` as an ordered array of complete bind arguments for multiple
addresses. A later declaration of the same frontend preserves bindings unless
it explicitly sets `bind`. Each of `http_request` and `http_response` accepts
one rule or an array of rules. Requests run before backend selection.

```ruby
haproxy_frontend 'api' do
  mode 'http'
  bind %w(*:8080 *:8081)
  http_request ['del-header X-Route', 'set-header X-Route api']
  http_response 'del-header Server'
  default_backend 'apps'
end
```

## Examples

```ruby
haproxy_frontend 'http-in' do
  bind '*:80'
  default_backend 'servers'
end

haproxy_frontend 'tcp-in' do
  mode 'tcp'
  bind '*:3307'
  default_backend 'tcp-servers'
end
```

## TCP request inspection

Set `stick_table` to a table definition. Supply `tcp_request` as a string or
an ordered array of arguments. Repeated declarations append request rules
before HTTP requests and backend selection.

```ruby
haproxy_frontend 'edge' do
  mode 'tcp'
  bind '*:443'
  stick_table 'type ip size 10k expire 1m store conn_rate(10s)'
  tcp_request ['connection track-sc0 src', 'connection reject if { sc0_conn_rate gt 50 }']
  default_backend 'tls'
end
```
