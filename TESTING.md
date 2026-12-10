# Testing

Please refer to [the community cookbook documentation on testing](https://github.com/chef-cookbooks/community_cookbook_documentation/blob/main/TESTING.MD).

Run the config replacement regression as root on a disposable Linux node with
HAProxy, its package-created `haproxy` account and Chef or Cinc installed. Pass
the directory containing the `haproxy` and `yum-epel` cookbook directories.
Set `CHEF_CLIENT=chef-client` for Chef Infra Client.

```sh
sh test/verify_config_replacement.sh /path/to/cookbooks
```

The test converges an isolated config from the previous ownership defaults,
then checks that Chef rejects an invalid candidate and preserves the valid
file byte for byte.
