# frozen_string_literal: true

provides :haproxy_prometheus
unified_mode true
use '_partial/_config_file'

property :bind, String, default: '127.0.0.1:8405', regex: /\A[^\s#]+\z/
property :path, String, default: '/metrics', regex: %r{\A/[a-zA-Z0-9_./-]*\z}

action_class do
  include Haproxy::Cookbook::ResourceHelpers
end

action :create do
  haproxy_config_resource_init
  frontends = haproxy_config_resource.variables['frontend'] ||= {}
  raise ArgumentError, 'Metrics require a dedicated frontend name' if frontends.key?(new_resource.name) && !frontends[new_resource.name]['prometheus']

  frontends[new_resource.name] = {
    'prometheus' => true,
    'mode' => 'http',
    'bind' => [new_resource.bind],
    'http_request' => ["use-service prometheus-exporter if { path #{new_resource.path} }", 'deny'],
  }
end

action :delete do
  frontends = haproxy_config_resource&.variables&.fetch('frontend', nil)
  frontends.delete(new_resource.name) if frontends&.dig(new_resource.name, 'prometheus')
end
