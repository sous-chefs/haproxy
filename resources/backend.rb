# frozen_string_literal: true

provides :haproxy_backend

use '_partial/_config_file'
use '_partial/_extra_options'

property :mode, String,
          equal_to: %w(http tcp health),
          description: 'Set the running mode or protocol of the instance'

property :server, [String, Array],
          coerce: proc { |p| Array(p) },
          description: 'Servers the backend routes to'

property :tcp_request, [String, Array],
          coerce: proc { |p| Array(p) },
          description: 'HAProxy tcp-request settings'

property :acl, Array,
          description: 'Access control list items'

property :option, Array,
          description: 'Array of HAProxy option directives'

property :hash_type, String,
          equal_to: %w(consistent map-based),
          description: 'Specify a method to use for mapping hashes to servers'

property :stick_table, String
property :stick, [String, Array]
property :tcp_check, [String, Array]
property :tcp_response, [String, Array]
property :balance, String
property :default_server, String
property :server_template, [String, Array]
property :http_check, [String, Array]
property :http_request, [String, Array]
property :http_response, [String, Array]

unified_mode true

action_class do
  include Haproxy::Cookbook::ResourceHelpers
end

action :create do
  haproxy_config_resource_init

  haproxy_config_resource.variables['backend'] ||= {}

  haproxy_config_resource.variables['backend'][new_resource.name] ||= {}
  haproxy_config_resource.variables['backend'][new_resource.name]['mode'] = new_resource.mode if property_is_set?(:mode)

  backend = haproxy_config_resource.variables['backend'][new_resource.name]
  backend['balance'] = new_resource.balance if property_is_set?(:balance)
  backend['default_server'] = new_resource.default_server if property_is_set?(:default_server)
  backend['stick_table'] = new_resource.stick_table if property_is_set?(:stick_table)
  append_directives(backend, :stick, :tcp_check, :tcp_response, :server_template, :http_check, :http_request, :http_response)

  if property_is_set?(:server)
    haproxy_config_resource.variables['backend'][new_resource.name]['server'] ||= []
    haproxy_config_resource.variables['backend'][new_resource.name]['server'].push(new_resource.server)
  end

  if property_is_set?(:tcp_request)
    haproxy_config_resource.variables['backend'][new_resource.name]['tcp_request'] ||= []
    haproxy_config_resource.variables['backend'][new_resource.name]['tcp_request'].push(new_resource.tcp_request)
  end

  if property_is_set?(:acl)
    haproxy_config_resource.variables['backend'][new_resource.name]['acl'] ||= []
    haproxy_config_resource.variables['backend'][new_resource.name]['acl'].push(new_resource.acl)
  end

  if property_is_set?(:option)
    haproxy_config_resource.variables['backend'][new_resource.name]['option'] ||= []
    haproxy_config_resource.variables['backend'][new_resource.name]['option'].concat(new_resource.option)
  end

  haproxy_config_resource.variables['backend'][new_resource.name]['hash_type'] = new_resource.hash_type if property_is_set?(:hash_type)
  haproxy_config_resource.variables['backend'][new_resource.name]['extra_options'] = new_resource.extra_options if property_is_set?(:extra_options)
end

action :delete do
  haproxy_config_resource&.variables&.fetch('backend', nil)&.delete(new_resource.name)
end
