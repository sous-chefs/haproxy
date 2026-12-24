# frozen_string_literal: true

module Haproxy
  module Cookbook
    module ConfigSnapshot
      module_function

      def read(source, restoring:, allowed:)
        contents = File.open(source, File::RDONLY | File::NOFOLLOW | File::NONBLOCK) do |file|
          raise ArgumentError, 'Expected a regular HAProxy configuration file' unless file.stat.file?

          file.binmode.read
        end
        return contents unless restoring

        # Check the bytes passed to Chef before HAProxy can process the candidate.
        ExecutionPolicy.validate!(contents, allowed)
        TlsPolicy.validate!(contents)
        contents
      rescue Errno::ELOOP
        raise ArgumentError, 'Refusing a symlinked HAProxy configuration file'
      rescue ArgumentError => e
        raise ArgumentError, e.message.sub('haproxy_config_global', 'haproxy_config_backup'), cause: nil
      end
    end
  end
end
