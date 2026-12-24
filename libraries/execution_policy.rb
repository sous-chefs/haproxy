# frozen_string_literal: true

module Haproxy
  module Cookbook
    module ExecutionPolicy
      DIRECTIVES = %w(lua-load lua-load-per-thread external-check insecure-fork-wanted insecure-setuid-wanted).freeze

      module_function

      def validate!(config, allowed)
        config.each_line do |line|
          directive, option = line.split(nil, 3).first(2).map { |word| word.delete(%q('"\\)).downcase }
          directive = option if directive == 'option' && option == 'external-check'
          next unless DIRECTIVES.include?(directive)
          next if allowed.include?(directive)

          raise ArgumentError, "Acknowledge #{directive} in haproxy_config_global allowed_execution_directives before enabling it"
        end
        true
      end
    end
  end
end
