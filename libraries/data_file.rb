# frozen_string_literal: true

module Haproxy
  module Cookbook
    module DataFile
      # A leading hash comments out the record. A newline would create another one.
      def self.record?(value)
        value.is_a?(String) && !value.empty? && value == value.strip &&
          !value.start_with?('#') && !value.match?(/[\r\n\x00]/)
      end

      def data_file_path(suffix)
        new_resource.path || "/etc/haproxy/#{new_resource.file_name}.#{suffix}"
      end

      def write_data_file(suffix, data)
        file data_file_path(suffix) do
          content data
          owner new_resource.owner
          group new_resource.group
          mode new_resource.mode
          atomic_update true
        end
      end
    end
  end
end
