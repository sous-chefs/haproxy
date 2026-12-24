# haproxy_acl_file

Manage a list of patterns for HAProxy's `-f` ACL option. Match addresses, paths or other samples using the ACL declared in the consuming section.

```ruby
haproxy_acl_file 'operators' do
  entries %w(192.0.2.0/24 2001:db8::/32)
end

haproxy_frontend 'admin' do
  mode 'http'
  bind '*:8080'
  acl ['operator src -f /etc/haproxy/operators.acl']
  http_request 'deny unless operator'
  default_backend 'admin'
end
```

Declare the file before using it. Configure a reload for changes to the pattern list. Make sure an empty list has the intended effect in your allow or deny rule.

## Actions

* `:create` (default) atomically replaces the file when needed.
* `:delete` removes only this file. Remove its references first.

## Properties

| Property | Type | Default | Description |
| --- | --- | --- | --- |
| `entries` | Array | Required on create | One single-line string per pattern. An empty array clears the file. |
| `path` | String | `/etc/haproxy/NAME.acl` | Absolute path in an existing directory. Use a simple filename stem for the resource name. |
| `owner` | String | `root` | File owner. |
| `group` | String | `haproxy` | File group. |
| `mode` | String | `0640` | File permissions. |
