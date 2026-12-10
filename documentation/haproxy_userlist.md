# haproxy_userlist

[Back To Resource List](https://github.com/sous-chefs/haproxy#resources)

Control access to frontend/backend/listen sections or to http stats by allowing only authenticated and authorized users.

Introduced: v4.1.0

## Actions

* `:create`
* `:delete` removes the entire named userlist from the generated configuration.
  Deleting an absent userlist does nothing. Other userlists remain unchanged.

## Properties

This resource also uses the following partial resources:

* [_config_file](partial_config_file.md)

| Name    | Type | Default | Description                                      | Allowed Values |
| ------- | ---- | ------- | ------------------------------------------------ | -------------- |
| `group` | Hash | None    | Adds group `<groupname>` to the current userlist |                |
| `user`  | Hash | None    | Adds user `<username>` to the current userlist   |                |

Use `config_owner` and `config_group` to set filesystem ownership. They default
to `root` and `haproxy` respectively. The `user` and `group` hashes define
authentication entries.

## Examples

```ruby
haproxy_userlist 'mylist' do
  group 'operators' => 'users alice'
  user 'alice' => "password #{credentials.fetch('alice_password_hash')}"
end
```

Read `credentials` from your secret store. Store a password hash supported by
the target system's `crypt(3)`, such as SHA-512 crypt.

```ruby
haproxy_userlist 'mylist' do
  action :delete
end
```
