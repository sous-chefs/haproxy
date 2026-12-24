# haproxy_config_global

[Back To Resource List](https://github.com/sous-chefs/haproxy#resources)

Parameters in the "global" section are process-wide and often OS-specific.

They are generally set once for all and do not need being changed once correct.

Introduced: v4.0.0

## Actions

* `:create`

## Properties

This resource also uses the following partial resources:

* [_config_file](partial_config_file.md)
* [_extra_options](partial_extra_options.md)

| Name            | Type                  | Default                                                                                       | Description                                                                                        | Allowed Values   |
| --------------- | --------------------- | --------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------- | ---------------- |
| `pidfile`       | String                | `/var/run/haproxy.pid`                                                                        | Writes PIDs of all daemons into file `<pidfile>`                                                   |                  |
| `log`           | String, Array         | `/dev/log syslog info`                                                                        | Adds a global syslog server                                                                        |                  |
| `daemon`        | TrueClass, FalseClass | `true`                                                                                        | Makes the process fork into background                                                             |                  |
| `debug_option`  | String                | `quiet`                                                                                       | Sets the debugging mode                                                                            | `quiet`, `debug` |
| `stats`         | Hash                  | `{socket: "/var/run/haproxy.sock user #{haproxy_user} group #{haproxy_group}",timeout: '2m'}` | Enable stats with various options                                                                  |                  |
| `maxconn`       | Integer               | `4096`                                                                                        | Sets the maximum per-process number of concurrent connections                                      |                  |
| `chroot`        | String                | None                                                                                          | Changes current directory to `<jail dir>` and performs a chroot() there before dropping privileges |                  |
| `log_tag`       | String                | `haproxy`                                                                                     | Specifies the log tag to use for all outgoing logs                                                 |                  |
| `tuning`        | Hash                  | None                                                                                          | A hash of `tune.<options>`                                                                         |                  |
| `extra_options` | Hash                  | None                                                                                          | Used for setting any HAProxy directives                                                            |                  |

### TLS minimum

The standard template requires TLS 1.2 or newer for frontend and backend
TLS. Additional bind or server options retain that minimum. Supply
`ssl-min-ver TLSv1.3` for a stricter minimum. Arrays of TLS options are
combined into a single line.

```ruby
haproxy_config_global 'global' do
  extra_options 'ssl-default-bind-options' => 'no-tls-tickets',
                'ssl-default-server-options' => 'ssl-min-ver TLSv1.3'
end
```

For plaintext-only configurations on older packages, `tls_minimum_1_2 false`
omits the global defaults. Without an applicable global default, configure
the minimum directly on each TLS endpoint. This also applies when using a
custom template or omitting the global resource.

Chef checks the rendered candidate before replacing the file, even when
`validate_config false` skips the HAProxy binary check. It rejects obsolete
minimum, maximum and forced protocol versions. Use `ssl-min-ver TLSv1.3`
instead of `no-tlsv12`. The check also rejects `ssl-server-verify none`
and backend `verify none`. Configure verified origins with a trusted CA
and the intended hostname, for example:

```ruby
haproxy_backend 'app' do
  server 'api 192.0.2.10:443 ssl verify required ca-file /etc/haproxy/ca.pem verifyhost api.example.org'
end
```

These checks apply to literal directives in the managed configuration.
Review external certificate lists, dynamic substitutions and unmanaged
files separately. Incoming client-certificate policy remains independent
of server verification.

### Lua and external execution

The cookbook blocks Lua loading and external health check execution by
default. Review the code, its ownership and the HAProxy process privileges
before listing each required directive in `allowed_execution_directives`.

```ruby
haproxy_config_global 'global' do
  allowed_execution_directives ['lua-load']
  extra_options 'lua-load' => '/etc/haproxy/approved.lua'
end
```

The allowed names are `lua-load`, `lua-load-per-thread`, `external-check`,
`insecure-fork-wanted` and `insecure-setuid-wanted`. Each acknowledgement
applies only to that directive in the managed file. For example,
`external-check` covers the global directive, backend `option external-check`
and its command and path settings. It does not enable forking. Acknowledgement
does not add a directive to the configuration.

Custom templates go through the same candidate checks. Declare
`haproxy_config_global` for the same configuration file to acknowledge
a directive in a custom template. Without a global resource the list is empty.

## Examples

```ruby
haproxy_config_global '' do
  chroot '/var/lib/haproxy'
  daemon true
  maxconn 256
  log '/dev/log local0'
  log_tag 'WARDEN'
  pidfile '/var/run/haproxy.pid'
  stats socket: '/var/lib/haproxy/stats level admin'
  tuning 'bufsize' => '262144'
end
```

```ruby
haproxy_config_global 'global' do
  daemon false
  maxconn 4097
  chroot '/var/lib/haproxy'
  stats socket: '/var/lib/haproxy/haproxy.stat mode 600 level admin',
        timeout: '2m'
end
```
