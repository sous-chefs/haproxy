# frozen_string_literal: true

provides :haproxy_server_state
unified_mode true
use '_partial/_config_file'

property :state_file, String, name_property: true, regex: %r{\A/(?:[\w-][\w.-]*/)*[\w-][\w.-]*\z}
property :socket_path, String, default: '/var/run/haproxy.sock', regex: %r{\A/(?:[\w-][\w.-]*/)*[\w-][\w.-]*\z}

property :reload_unit, String, description: 'Optional systemd unit to reload after a successful save'

action_class do
  include Haproxy::Cookbook::ResourceHelpers

  def validate_state_path!
    path = new_resource.state_file
    if [new_resource.socket_path, new_resource.config_file].include?(path) ||
       ::File.symlink?(path) || (::File.exist?(path) && !::File.file?(path))
      raise ArgumentError, 'State must be a regular file separate from the configuration and socket'
    end
  end
end

action :create do
  sections = haproxy_config_resource&.variables
  unless sections && sections['global'] && sections['defaults']
    raise ArgumentError, 'Declare global and defaults before haproxy_server_state'
  end

  validate_state_path!

  sections['global']['server_state'] = { path: new_resource.state_file, socket: new_resource.socket_path }
  sections['defaults']['load_server_state'] = true
end

action :delete do
  sections = haproxy_config_resource&.variables
  if sections&.dig('global', 'server_state', :path) == new_resource.state_file
    sections['global'].delete('server_state')
    sections['defaults']&.delete('load_server_state')
  end
end

action :save do
  validate_state_path!

  file new_resource.state_file do
    owner 'root'
    group 'root'
    mode '0600'
    backup false
    sensitive true
    atomic_update true
    content lazy { Haproxy::Cookbook::ServerState.capture(new_resource.socket_path) }
  end

  if new_resource.reload_unit
    systemd_unit new_resource.reload_unit do
      action :reload
    end
  end
end
