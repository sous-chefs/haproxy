# frozen_string_literal: true

require 'shellwords'

module Haproxy
  module Cookbook
    module TlsPolicy
      BIND_DEFAULT = 'ssl-default-bind-options'
      SERVER_DEFAULT = 'ssl-default-server-options'
      BIND_DIRECTIVES = %w(bind default-bind).freeze
      SERVER_DIRECTIVES = %w(server server-template default-server peer tcp-check http-check).freeze
      POSITIONAL = { 'bind' => 1, 'server' => 1, 'server-template' => 3, 'peer' => 2 }.freeze
      MINIMUM = 'ssl-min-ver TLSv1.2'

      module_function

      def global_options(options, enabled)
        extras = (options || {}).transform_keys(&:to_s)
        defaults = {}
        [BIND_DEFAULT, SERVER_DEFAULT].each do |key|
          next unless enabled || extras.key?(key)

          flags = Array(extras.delete(key)).join(' ').strip
          raise ArgumentError, 'Use a single TLS options line' if flags.match?(/[\r\n#]/)

          defaults[key] = minimum?(tokens(flags)) ? flags : "#{MINIMUM} #{flags}".strip
        end
        defaults.merge(extras)
      end

      # Check the candidate, including options supplied by custom templates.
      # Do not echo directive contents: these can contain private information.
      def validate!(config)
        floors = {}
        config.each_line.with_index(1) do |line, number|
          next unless line.lstrip.match?(/\A(?:ssl-|bind\b|default-|server\b|peer\b|(?:tcp|http)-check\b)/i)

          next if line.lstrip.match?(/\A(?:tcp|http)-check\s+(?!connect\b)/i)

          directive, *options = tokens(line)
          options = options.drop(POSITIONAL.fetch(directive, 0))
          case directive
          when 'ssl-server-verify'
            require_verification!(options.first, number)
            next
          when BIND_DEFAULT, *BIND_DIRECTIVES
            scope = BIND_DEFAULT
          when SERVER_DEFAULT, *SERVER_DIRECTIVES
            scope = SERVER_DEFAULT
          else
            next
          end

          options.each_with_index do |option, index|
            case option
            when 'ssl-min-ver', 'ssl-max-ver'
              unless %w(tlsv1.2 tlsv1.3).include?(options[index + 1])
                raise ArgumentError, "TLS 1.2 or newer required at line #{number}"
              end
            when 'force-sslv3', 'force-tlsv10', 'force-tlsv11'
              raise ArgumentError, "Obsolete TLS version at line #{number}"
            when 'no-tlsv12'
              raise ArgumentError, "Use ssl-min-ver TLSv1.3 instead of no-tlsv12 at line #{number}"
            when 'verify'
              require_verification!(options[index + 1], number) if scope == SERVER_DEFAULT
            end
          end

          if directive == scope
            floors[scope] = minimum?(options)
          elsif options.any? { |option| %w(ssl check-ssl).include?(option) } && !floors[scope] && !minimum?(options)
            raise ArgumentError, "Missing TLS minimum at line #{number}. Set ssl-min-ver TLSv1.2 or enable global TLS defaults."
          end
        end
        true
      end

      def tokens(line)
        Shellwords.split(line.sub(/\s+#.*\z/m, '')).map(&:downcase)
      rescue ArgumentError
        raise ArgumentError, 'Unable to parse TLS options'
      end

      def minimum?(options)
        options.any? { |option| %w(ssl-min-ver force-tlsv12 force-tlsv13).include?(option) }
      end

      def require_verification!(value, number)
        raise ArgumentError, "Backend TLS verification must be required at line #{number}" unless value == 'required'
      end
    end
  end
end
