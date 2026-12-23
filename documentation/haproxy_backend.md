# haproxy_backend

[Back To Resource List](https://github.com/sous-chefs/haproxy#resources)

Backend describes a set of servers to which the proxy will connect to forward incoming connections.

Introduced: v4.0.0

## Actions

* `:create`
* `:delete`

## Properties

This resource also uses the following partial resources:

* [_config_file](partial_config_file.md)
* [_extra_options](partial_extra_options.md)

| Name            | Type          | Default | Description                                           | Allowed Values             |
| --------------- | ------------- | ------- | ----------------------------------------------------- | -------------------------- |
| `mode`          | String        | None    | Set the running mode or protocol of the instance      | `http`, `tcp`              |
| `server`        | String, Array | None    | Servers the backend routes to                         |                            |
| `tcp_request`   | String, Array | None    | HAProxy `tcp-request` settings                        |                            |
| `acl`           | Array         | None    | Access control list items                             | Allowed HAProxy acl values |
| `option`        | Array         | None    | Array of HAProxy `option` directives                  |                            |
| `extra_options` | Hash          | None    | Used for setting any HAProxy directives               |                            |
| `hash_type`     | String        | None    | Specify a method to use for mapping hashes to servers | `consistent`, `map-based`  |

## Traffic and health checks

Set `balance` to an algorithm and `default_server` to shared server settings.
Both take a string. The `server_template`, `http_check`, `http_request` and
`http_response` properties accept a single string or an ordered array of
arguments. Defaults precede server templates and static servers. Enable
HTTP checks with `option ['httpchk']`.

```ruby
haproxy_backend 'apps' do
  mode 'http'
  balance 'leastconn'
  default_server 'inter 3s fall 2 rise 2'
  server_template 'app 2 127.0.0.1:8080 check'
  option ['httpchk']
  http_check ['send meth GET uri /status', 'expect status 200']
  http_request 'set-header X-Route apps'
  http_response 'del-header Server'
end
```

## Examples

```ruby
haproxy_backend 'servers' do
  server ['server1 127.0.0.1:8000 maxconn 32']
end
```

```ruby
haproxy_backend 'tiles_public' do
  server ['tile0 10.0.0.10:80 check weight 1 maxconn 100',
          'tile1 10.0.0.10:80 check weight 1 maxconn 100']
  tcp_request ['content track-sc2 src',
               'content reject if conn_rate_abuse mark_as_abuser']
  option %w(httplog dontlognull forwardfor)
  acl ['conn_rate_abuse sc2_conn_rate gt 3000',
       'data_rate_abuse sc2_bytes_out_rate gt 20000000',
       'mark_as_abuser sc1_inc_gpc0 gt 0',
     ]
  extra_options(
    'stick-table' => 'type ip size 200k expire 2m store conn_rate(60s),bytes_out_rate(60s)',
    'http-request' => 'set-header X-Public-User yes'
  )
end
```

## Persistence and TCP checks

Set `stick_table` to a table definition and `stick` to the persistence rules.
Use `tcp_check` with `option ['tcp-check']` and checked servers to configure
health probes. Use `tcp_response` to inspect server responses. Each rule
property accepts a single argument string or an ordered array. Repeated
declarations append rules of the same kind.

```ruby
haproxy_backend 'mail' do
  mode 'tcp'
  stick_table 'type ip size 10k expire 30m'
  stick 'on src'
  option ['tcp-check']
  tcp_check ['connect', 'expect string 220']
  tcp_response ['inspect-delay 2s', 'content accept']
  server 'smtp 127.0.0.1:2525 check'
end
```
