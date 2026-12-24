# frozen_string_literal: true

provides :haproxy_service

include Haproxy::Cookbook::Helpers

use '_partial/_config_file'

property :bin_prefix, String,
          default: '/usr',
          description: 'Bin location of the haproxy binary, defaults to /usr'

property :service_name, String,
          default: 'haproxy'

property :systemd_unit_content, [String, Hash],
          default: lazy { default_systemd_unit_content },
          description: 'HAProxy systemd unit contents'

property :config_test, [true, false],
          default: true,
          description: 'Perform configuration file test before performing service action'

property :config_test_fail_action, Symbol,
          equal_to: %i(raise log),
          default: :raise,
          description: 'Action to perform upon configuration test failure.'

unified_mode true

action_class do
  include Haproxy::Cookbook::Helpers

  def configured_server_state
    find_resource!(:template, new_resource.config_file).variables.dig('global', 'server_state')
  rescue Chef::Exceptions::ResourceNotFound
    nil
  end

  def do_service_action(resource_action)
    validate = new_resource.config_test && %i(start restart reload).include?(resource_action)
    preflight = -> { config_valid_for_service_action?(resource_action) }
    unit_name = "#{new_resource.service_name}.service"

    with_run_context(:root) do
      state = configured_server_state if resource_action == :reload
      if state
        # Chef continues running delayed actions after errors. Keep the snapshot
        # and reload together so a failed capture never triggers the reload.
        declare_resource(:haproxy_server_state, "reload #{unit_name}") do
          config_file new_resource.config_file
          state_file state[:path]
          socket_path state[:socket]
          reload_unit unit_name
          only_if { preflight.call } if validate
          action :nothing
        end.delayed_action(:save)
      else
        declare_resource(:systemd_unit, unit_name) do
          only_if { preflight.call } if validate
        end.delayed_action(resource_action)
      end
    end
  end

  def config_valid_for_service_action?(resource_action)
    unless ::File.exist?(new_resource.config_file)
      Chef::Log.warn("Configuration file does not exist for #{new_resource.service_name}, skipping the service preflight")
      return true
    end

    binary = ::File.join(new_resource.bin_prefix, 'sbin', 'haproxy')
    cmd = Mixlib::ShellOut.new(binary, '-Ws', '-c', '-q', '-f', new_resource.config_file)
    return true if cmd.run_command.exitstatus == 0

    message = "Configuration test failed for #{new_resource.config_file}. Aborting #{new_resource.service_name} #{resource_action}."
    raise message if new_resource.config_test_fail_action == :raise

    Chef::Log.error(message)
    false
  end
end

action :create do
  with_run_context :root do
    declare_resource(:file, '/etc/default/haproxy') do
      content ''
      owner 'root'
      group 'root'
      mode '0644'
    end

    declare_resource(:systemd_unit, "#{new_resource.service_name}.service") do
      content new_resource.systemd_unit_content
      triggers_reload true
      action :create
    end
  end
end

action :delete do
  with_run_context :root do
    declare_resource(:file, '/etc/default/haproxy').action(:delete)
    declare_resource(:systemd_unit, "#{new_resource.service_name}.service").action(%i(stop disable delete))
  end
end

%i(start stop restart reload enable disable).each do |action_type|
  send(:action, action_type) { do_service_action(action) }
end
