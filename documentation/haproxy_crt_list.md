# haproxy_crt_list

Manage an ordered TLS certificate list. Each line starts with an absolute PEM path and may include HAProxy SSL options and SNI filters. Order matters when selecting the default certificate.

```ruby
haproxy_crt_list 'public' do
  entries [
    '/etc/haproxy/certs/default.pem',
    '/etc/haproxy/certs/web.pem [alpn h2,http/1.1] www.example.com',
  ]
end

haproxy_frontend 'https' do
  mode 'http'
  bind '*:443 ssl crt-list /etc/haproxy/public.crt-list'
  default_backend 'web'
end
```

Use TLS 1.2 or newer for per-certificate settings. The resource rejects older protocol versions and ambiguous brackets. Use `ssl-min-ver TLSv1.3` instead of `no-tlsv12`.

Manage the certificates and keys separately. Ensure the PEM files exist before validating the frontend, then reload HAProxy when the list changes. Check your HAProxy version supports the options you choose.

## Actions

* `:create` (default) atomically replaces the list when needed.
* `:delete` removes the list only. Remove its references first. Certificate files remain untouched.

## Properties

| Property | Type | Default | Description |
| --- | --- | --- | --- |
| `entries` | Array | Required on create | One or more single-line strings starting with an absolute path. |
| `path` | String | `/etc/haproxy/NAME.crt-list` | Absolute path in an existing directory. Use a simple filename stem for the resource name. |
| `owner` | String | `root` | File owner. |
| `group` | String | `haproxy` | File group. |
| `mode` | String | `0640` | File permissions. |
