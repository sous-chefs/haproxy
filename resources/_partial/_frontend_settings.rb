# frozen_string_literal: true

action_class do
  include Haproxy::Cookbook::ResourceHelpers

  def target_frontend(name)
    frontend = haproxy_config_resource&.variables&.dig('frontend', name)
    raise ArgumentError, "Declare haproxy_frontend[#{name}] first" unless frontend && frontend['bind'] && !frontend['prometheus']

    frontend
  end

  def http_frontend?(frontend)
    (frontend['mode'] || haproxy_config_resource.variables.dig('defaults', 'mode')) == 'http'
  end
end
