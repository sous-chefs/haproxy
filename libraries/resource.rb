# frozen_string_literal: true

module Haproxy
  module Cookbook
    module ResourceHelpers
      def haproxy_config_resource_init
        haproxy_config_resource_create unless haproxy_config_resource_exist?
      end

      def haproxy_config_resource
        return unless haproxy_config_resource_exist?

        find_resource!(:template, new_resource.config_file)
      end

      def haproxy_bindings(bind)
        return Array(bind) unless bind.is_a?(Hash)

        bind.flat_map do |addresses, ports|
          Array(addresses).product(Array(ports)).map { |combo| combo.join(' ').strip }
        end
      end

      def append_directives(section, *keys)
        keys.each do |key|
          next unless property_is_set?(key)

          section[key.to_s] ||= []
          section[key.to_s].concat(Array(new_resource.public_send(key)))
        end
      end

      private

      def haproxy_config_resource_exist?
        !find_resource!(:template, new_resource.config_file).nil?
      rescue Chef::Exceptions::ResourceNotFound
        false
      end

      def haproxy_config_resource_create
        validation_binary = -> { haproxy_config_validation_binary }

        with_run_context(:root) do
          declare_resource(:directory, ::File.dirname(new_resource.config_file)) do
            owner new_resource.config_owner
            group new_resource.config_group
            mode new_resource.config_dir_mode

            recursive true

            action :create
          end

          declare_resource(:template, new_resource.config_file) do
            cookbook new_resource.cookbook
            source new_resource.template

            owner new_resource.config_owner
            group new_resource.config_group
            mode new_resource.config_file_mode
            sensitive true
            atomic_update true

            verify do |candidate|
              config = ::File.read(candidate)
              allowed = variables.dig('global', 'allowed_execution_directives') || []
              Haproxy::Cookbook::ExecutionPolicy.validate!(config, allowed)
              Haproxy::Cookbook::TlsPolicy.validate!(config)
            end

            if new_resource.validate_config
              verify do |candidate|
                result = Mixlib::ShellOut.new(validation_binary.call, '-c', '-q', '-f', candidate).run_command
                # HAProxy reports a valid configuration with no enabled listeners as status 2.
                [0, 2].include?(result.exitstatus)
              end
            end

            helpers(Haproxy::Cookbook::TemplateHelpers)

            action :nothing
            delayed_action :create
          end
        end
      end

      def haproxy_config_validation_binary
        return new_resource.config_validation_binary if new_resource.config_validation_binary

        services = run_context.root_run_context.resource_collection.select do |resource|
          resource.declared_type == :haproxy_service && resource.config_file == new_resource.config_file
        end
        ::File.join(services.last&.bin_prefix || '/usr', 'sbin', 'haproxy')
      end
    end
  end
end
