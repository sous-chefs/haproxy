# haproxy_config_backup

Use a named snapshot for configuration rollback. Create the backup in a
trusted, existing directory before replacing the live configuration.

```ruby
haproxy_config_backup '/etc/haproxy/last-good.cfg' do
  config_file '/etc/haproxy/haproxy.cfg'
end
```

To snapshot the rendered configuration whenever Chef updates the template,
subscribe to its changes. A separate delayed action may run before the template
is rendered and copy the package defaults. Choose a separate path per generation
for longer retention.

```ruby
haproxy_config_backup '/etc/haproxy/last-good.cfg' do
  action :nothing
  subscribes :create, 'template[/etc/haproxy/haproxy.cfg]', :immediately
end
```

Restore in a separate recovery run. Avoid scheduling a new template at the same
path in that run. Request a service reload separately when ready.

```ruby
haproxy_config_backup '/etc/haproxy/last-good.cfg' do
  action :restore
end
```

* `:create` saves a root-only copy with mode `0600`.
* `:restore` applies `config_owner`, `config_group` and `config_file_mode`, which
  default to `root`, `haproxy` and `0640`.
* `:delete` removes the backup and leaves the active configuration in place.

Both write actions validate changed contents before atomic replacement using
`/usr/sbin/haproxy -c -q -f`. For a source install, set
`config_validation_binary` to the installed binary. A candidate must pass with
status zero, including at least one enabled listener. The configuration and
backup must be different regular files. The snapshot covers the configuration
file alone. Keep referenced certificates, maps and other files available.
