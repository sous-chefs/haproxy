# frozen_string_literal: true

provides :haproxy_runtime_socket
unified_mode true
use '_partial/_config_file'

property :socket_path, String, name_property: true,
                               regex: %r{\A/(?:[\w-][\w.-]*/)*[\w-][\w.-]*\z}
property :mode, String, default: '0600', regex: /\A0[0-7]{3}\z/
property :level, String, default: 'user', equal_to: %w(user operator admin)

action_class do
  include Haproxy::Cookbook::ResourceHelpers
end

action :create do
  global = haproxy_config_resource&.variables&.fetch('global', nil)
  raise ArgumentError, 'Declare haproxy_config_global before haproxy_runtime_socket' unless global

  [new_resource.user, new_resource.group].each do |account|
    raise ArgumentError, 'Invalid socket user or group' unless account.match?(/\A[\w.-]+\z/)
  end

  global['runtime_sockets'] ||= {}
  global['runtime_sockets'][new_resource.socket_path] = "user #{new_resource.user} group #{new_resource.group} mode #{new_resource.mode} level #{new_resource.level}"
end

action :delete do
  haproxy_config_resource&.variables&.dig('global', 'runtime_sockets')&.delete(new_resource.socket_path)
end
