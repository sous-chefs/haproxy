# frozen_string_literal: true

require 'shellwords'

module Haproxy
  module Cookbook
    module DataFile
      # A leading hash comments out the record. A newline would create another one.
      def self.record?(value)
        value.is_a?(String) && !value.empty? && value == value.strip &&
          !value.start_with?('#') && !value.match?(/[\r\n\x00]/)
      end

      def self.certificate_entry?(entry)
        return false unless record?(entry) && entry.start_with?('/')
        return true unless entry.match?(/[\[\]]/)

        match = entry.match(/\A[^\[\]]+\[([^\[\]]*)\][^\[\]]*\z/)
        return false unless match

        options = Shellwords.split(match[1]).map(&:downcase)
        options.each_with_index.all? do |option, index|
          case option
          when 'ssl-min-ver', 'ssl-max-ver'
            %w(tlsv1.2 tlsv1.3).include?(options[index + 1])
          when 'force-sslv3', 'force-tlsv10', 'force-tlsv11', 'no-tlsv12'
            false
          else
            true
          end
        end
      rescue ArgumentError
        false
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
