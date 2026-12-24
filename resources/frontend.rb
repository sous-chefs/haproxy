# frozen_string_literal: true

provides :haproxy_frontend

use '_partial/_config_file'
use '_partial/_extra_options'

property :bind, [String, Hash, Array],
          default: '0.0.0.0:80',
          description: 'String or array of bind lines, or a hash of addresses and options'

property :mode, String,
          equal_to: %w(http tcp health),
          description: 'Set the running mode or protocol of the instance'

property :maxconn, [Integer, String],
          coerce: proc(&:to_s),
          description: 'Sets the maximum per-process number of concurrent connections'

property :default_backend, String,
          description: 'Specify the backend to use when no "use_backend" rule has been matched'

property :use_backend, Array,
          description: 'Switch to a specific backend if/unless an ACL-based condition is matched'

property :acl, Array,
          description: 'Access control list items'

property :option, Array,
          description: 'Array of HAProxy option directives'

property :stats, Hash,
          description: 'Enable stats with various options'

property :stick_table, String
property :tcp_request, [String, Array]
property :http_request, [String, Array]
property :http_response, [String, Array]

unified_mode true

action_class do
  include Haproxy::Cookbook::ResourceHelpers
end

action :create do
  haproxy_config_resource_init

  haproxy_config_resource.variables['frontend'] ||= {}

  haproxy_config_resource.variables['frontend'][new_resource.name] ||= {}
  frontend = haproxy_config_resource.variables['frontend'][new_resource.name]
  raise ArgumentError, 'Metrics require a dedicated frontend name' if frontend['prometheus']

  frontend['bind'] = haproxy_bindings(new_resource.bind) if !frontend.key?('bind') || property_is_set?(:bind)
  frontend['stick_table'] = new_resource.stick_table if property_is_set?(:stick_table)
  append_directives(frontend, :tcp_request, :http_request, :http_response)

  haproxy_config_resource.variables['frontend'][new_resource.name]['default_backend'] = new_resource.default_backend if property_is_set?(:default_backend)
  haproxy_config_resource.variables['frontend'][new_resource.name]['mode'] = new_resource.mode if property_is_set?(:mode)
  haproxy_config_resource.variables['frontend'][new_resource.name]['stats'] = new_resource.stats if property_is_set?(:stats)
  haproxy_config_resource.variables['frontend'][new_resource.name]['maxconn'] = new_resource.maxconn if property_is_set?(:maxconn)
  haproxy_config_resource.variables['frontend'][new_resource.name]['use_backend'] = new_resource.use_backend if property_is_set?(:use_backend)

  if property_is_set?(:acl)
    haproxy_config_resource.variables['frontend'][new_resource.name]['acl'] ||= []
    haproxy_config_resource.variables['frontend'][new_resource.name]['acl'].push(new_resource.acl)
  end

  if property_is_set?(:option)
    haproxy_config_resource.variables['frontend'][new_resource.name]['option'] ||= []
    haproxy_config_resource.variables['frontend'][new_resource.name]['option'].concat(new_resource.option)
  end

  haproxy_config_resource.variables['frontend'][new_resource.name]['extra_options'] = new_resource.extra_options if property_is_set?(:extra_options)
end

action :delete do
  haproxy_config_resource&.variables&.fetch('frontend', nil)&.delete(new_resource.name)
end
