# frozen_string_literal: true

module Haproxy
  module Cookbook
    module HttpPolicy
      def policy_frontend
        haproxy_config_resource&.variables&.dig('frontend', new_resource.frontend)
      end

      def add_policy(kind, directives)
        section = policy_frontend
        raise ArgumentError, "Declare haproxy_frontend #{new_resource.frontend} first" unless section && section['bind'] && !section['prometheus']

        mode = section['mode'] || haproxy_config_resource.variables.dig('defaults', 'mode')
        raise ArgumentError, 'HTTP policies require an HTTP frontend' if mode && mode != 'http'

        policies = section['http_policies'] ||= {}
        key = [kind, new_resource.name]
        if kind == :rate_limit
          occupied = section['stick_table'] || section.fetch('extra_options', {}).keys.map(&:to_s).include?('stick-table')
          occupied ||= policies.keys.any? { |other| other.first == :rate_limit && other != key }
          raise ArgumentError, 'The frontend already has a stick table' if occupied
        end

        if kind == :cors && policies.keys.any? { |other| other.first == :cors && other != key }
          raise ArgumentError, 'Only one CORS policy is allowed per frontend'
        end

        policies[key] = directives
      end

      def delete_policy(kind)
        policy_frontend&.fetch('http_policies', nil)&.delete([kind, new_resource.name])
      end
    end
  end
end
