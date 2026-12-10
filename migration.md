# Migrating to the Resource-Only API

The haproxy cookbook exposes custom resources as its production API. Wrapper
cookbooks should declare those resources directly instead of including a
production recipe or configuring HAProxy through node attributes.

## Replace Recipe and Attribute Usage

Replace attribute-driven recipe usage such as:

```ruby
node.default['haproxy']['install_method'] = 'package'
include_recipe 'haproxy'
```

with explicit resource declarations:

```ruby
haproxy_install 'package'

haproxy_config_global 'global'

haproxy_config_defaults 'defaults' do
  mode 'http'
  timeout(
    'connect' => '5s',
    'client' => '50s',
    'server' => '50s'
  )
end

haproxy_service 'haproxy' do
  action %i(create enable start)
end
```

Declare frontends, backends, listeners, ACLs, resolvers, and other configuration
sections with the corresponding resources listed in the
[README](README.md#resources). Properties on those resources replace cookbook
attributes and make each wrapper cookbook's HAProxy contract explicit.

## Package and Source Installation

Package installation uses the platform package manager:

```ruby
haproxy_install 'package'
```

Source installation requires a version, URL, and matching SHA-256 checksum when
overriding the cookbook defaults:

```ruby
haproxy_install 'source' do
  source_version '3.2.28'
  source_url 'https://www.haproxy.org/download/3.2/src/haproxy-3.2.28.tar.gz'
  source_checksum '56d08f65cfa756e95e8b64b76e28bdd5163c52d8a633dfa6a553f641e575698e'
end
```

## Removal

Use the resources' removal actions to reverse managed state:

```ruby
haproxy_service 'haproxy' do
  action :delete
end

haproxy_install 'package' do
  action :remove
end
```

The service delete action stops and disables the unit before removing it. The
source install remove action deletes the compiled HAProxy binary, legacy
wrapper when applicable, man page, installed documentation, downloaded archive, and extracted source
directory.

## Platform Constraints

Review [AGENTS.md](AGENTS.md) before changing HAProxy release tracks
or relying on distribution packages. The test cookbook under
`test/cookbooks/test` is development-only and is not a production entrypoint.

## Configuration ownership and deletion

Use `config_owner` and `config_group` to set ownership of the configuration
file and directory. For `haproxy_userlist`, `user` and `group` remain hashes
of HAProxy authentication entries. Configuration ownership defaults to `root:haproxy`.
Deleting a userlist removes its entire named section. Deleting an absent ACL,
backend rule or userlist leaves the configuration untouched.

Service units use the binary under `bin_prefix` in master-worker mode (`-Ws`).
HAProxy versions older than 1.8 require an explicit custom unit and are outside
the supported platform matrix.

## Configuration and source install hardening

* Chef now manages the config directory as `root:haproxy` with mode `0750`
  and the configuration file as `root:haproxy` with mode `0640`. On upgrade,
  move any scripts that write the config as the daemon user to a privileged
  deployment step. Use `config_owner` and `config_group` for custom layouts.
* Chef checks a changed configuration with `haproxy -c` before replacing the
  live file. Install HAProxy and any referenced certificates, maps and other
  files before the template converges. The validator uses the binary from the
  matching `haproxy_service` resource, or `/usr/sbin/haproxy` by default.
  Set `config_validation_binary` for a standalone config with a custom binary
  or `validate_config false` on the first section resource to stage a config
  for validation elsewhere. Chef suppresses configuration diffs.
* The standard global configuration defaults to TLS 1.2 or newer for frontend
  and backend TLS. Set `tls_minimum_1_2 false` on `haproxy_config_global` for
  legacy endpoints or an HAProxy build without TLS support. Explicit
  `ssl-default-bind-options` and `ssl-default-server-options` in
  `extra_options` replace the corresponding defaults, so include the TLS
  minimum there if you add custom options. If you ship a custom template,
  make sure it renders the intended TLS options.
* Source installs now default to HAProxy 3.2.28. Custom versions require a
  matching SHA-256 checksum. The first converge may rebuild an existing
  source install to record and verify the installed binary and build options.
* Deployments that require FIPS must follow the platform vendor's instructions
  for a validated cryptographic module and verify that HAProxy uses it in
  approved mode. See the [OpenSSL FIPS module guide](https://docs.openssl.org/3.0/man7/fips_module/).
