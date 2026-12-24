# Frontend metrics, TLS, compression and logging

These resources use the same configuration file and delayed validation as
[haproxy_frontend](haproxy_frontend.md). Set the same `config_file` on all
related resources if you override the default. Use the cookbook template
or include the corresponding fields in your own template.

## haproxy_prometheus

Reserve a dedicated HTTP frontend for a HAProxy build with Prometheus support.
Set `use_promex true` for source installations. By default only the loopback
address accepts requests. The exporter serves the exact path and denies other
requests. Restrict network access before exposing the metrics elsewhere.

```ruby
haproxy_prometheus 'metrics' do
  bind '127.0.0.1:8405'
  path '/metrics'
end
```

## haproxy_tls_profile

Declare the target frontends first. A profile applies to every SSL binding
on each named frontend. Plain HTTP bindings are unchanged. Supply certificates
on the bindings. The minimum version defaults to TLSv1.2. TLSv1.3 requires
a compatible HAProxy and TLS library. Optional `ciphers` and `ciphersuites`
configure TLS 1.2 and TLS 1.3 cipher lists respectively. Omitting these
properties keeps the HAProxy defaults. For explicit lists, separate names
with colons. TLS 1.2 accepts ECDHE-RSA or ECDHE-ECDSA with AES128-GCM-SHA256,
AES256-GCM-SHA384 or CHACHA20-POLY1305. TLS 1.3 accepts
`TLS_AES_128_GCM_SHA256`, `TLS_AES_256_GCM_SHA384` or
`TLS_CHACHA20_POLY1305_SHA256`. Cipher aliases and security-level overrides
are rejected.

```ruby
haproxy_frontend 'web' do
  mode 'http'
  bind ['*:80', '*:443 ssl crt /etc/haproxy/web.pem']
end

haproxy_frontend 'api' do
  mode 'http'
  bind '*:8443 ssl crt /etc/haproxy/api.pem'
end

haproxy_tls_profile 'public' do
  frontends %w(web api)
  minimum_version 'TLSv1.2'
  alpn %w(h2 http/1.1)
end
```

## haproxy_compression

Name an existing HTTP frontend. The default algorithm is gzip. The default types
are HTML, plain text, CSS, JavaScript and JSON. The optional offload setting
removes the upstream Accept-Encoding header so HAProxy handles compression.
Enable compression only on appropriate responses for your application.

```ruby
haproxy_compression 'web' do
  types %w(text/plain text/css)
  offload true
end
```

## haproxy_logging

Name an existing frontend with a log destination. The default JSON format
includes client address, frontend, status and bytes. For a custom HAProxy
log format use a single line without single quotes. On HTTP frontends,
`request_id_header` adds a generated ID to upstream requests. Remove any
client-supplied copy of the header first if your application trusts this ID.

```ruby
haproxy_logging 'api' do
  format '%ci:%cp %ST %B %ID'
  request_id_header 'X-Request-ID'
end
```

The default action is `:create`. Use `:delete` with the same name to remove
the corresponding setting, named profile or dedicated metrics frontend from
the configuration being assembled. Deleting a missing resource is a no-op.
