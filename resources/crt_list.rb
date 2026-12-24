# frozen_string_literal: true

provides :haproxy_crt_list
unified_mode true

use '_partial/_data_file'

property :entries, Array,
          required: [:create],
          callbacks: { 'expected one or more certificate paths with optional TLS 1.2+ settings and SNI filters' => proc do |entries|
            !entries.empty? && entries.all? do |entry|
              Haproxy::Cookbook::DataFile.certificate_entry?(entry)
            end
          end }

action_class do
  include Haproxy::Cookbook::DataFile
end

action :create do
  write_data_file('crt-list', new_resource.entries.map { |entry| "#{entry}\n" }.join)
end

action :delete do
  file data_file_path('crt-list') do
    action :delete
  end
end
