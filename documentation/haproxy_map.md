# haproxy_map

Manage an ordered HAProxy map file. Use a frontend rule to choose how HAProxy matches keys. For example, look up a lower-case hostname and send unknown hosts to a fallback backend.

```ruby
haproxy_map 'applications' do
  entries(
    'grafana.example.com' => 'grafana',
    'jenkins.example.com' => 'jenkins'
  )
end

haproxy_frontend 'web' do
  mode 'http'
  bind '*:80'
  use_backend ['%[req.hdr(host),lower,map(/etc/haproxy/applications.map,fallback)]']
end
```

Define all three backends separately. Declare the file before the frontend so HAProxy can load it during validation. Arrange a reload when changing only file contents. A change to this resource does not rewrite the main configuration.

## Actions

* `:create` (default) atomically replaces the file when needed.
* `:delete` removes only this file. Remove its references first.

## Properties

| Property | Type | Default | Description |
| --- | --- | --- | --- |
| `entries` | Hash | Required on create | Single-token string keys and single-line string values, in declaration order. An empty hash clears the map. |
| `path` | String | `/etc/haproxy/NAME.map` | Absolute path in an existing directory. |
| `owner` | String | `root` | File owner. |
| `group` | String | `haproxy` | File group. |
| `mode` | String | `0640` | File permissions. |

Use a simple filename stem for the resource name. See the [HAProxy map file guide](https://www.haproxy.com/documentation/haproxy-configuration-tutorials/proxying-essentials/custom-rules/map-files/).
