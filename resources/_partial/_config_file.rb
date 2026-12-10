# frozen_string_literal: true

property :user, String,
          default: 'haproxy',
          description: 'Set to override default haproxy user, defaults to haproxy'

property :group, String,
          default: 'haproxy',
          description: 'Set to override default haproxy group, defaults to haproxy'

property :config_owner, String,
          default: 'root',
          description: 'Owner of the configuration directory and file'

property :config_group, String,
          default: lazy { group },
          description: 'Group of the configuration directory and file'

property :config_dir, String,
          default: '/etc/haproxy',
          desired_state: false,
          description: 'Set to override haproxy configuration directory'

property :config_dir_mode, String,
          default: '0750',
          description: 'Set to override haproxy config dir mode, defaults to 0750'

property :config_file, String,
          default: lazy { ::File.join(config_dir, 'haproxy.cfg') },
          desired_state: false,
          description: 'Set to override haproxy configuration file, defaults to <config_dir>/haproxy.cfg'

property :config_file_mode, String,
          default: '0640',
          description: 'Set to override default haproxy config file mode, defaults to 0640'

property :cookbook, String,
          default: 'haproxy',
          desired_state: false,
          description: 'Template source cookbook for the haproxy configuration file'

property :template, String,
          default: 'haproxy.cfg.erb',
          desired_state: false,
          description: 'Template source file for the haproxy configuration file'

property :validate_config, [true, false],
          default: true,
          desired_state: false,
          description: 'Validate the rendered configuration before replacing the existing file'

property :config_validation_binary, String,
          desired_state: false,
          description: 'Override the HAProxy binary used to validate the rendered configuration'
