# frozen_string_literal: true

provides :haproxy_acl_file
unified_mode true

use '_partial/_data_file'

property :entries, Array,
          required: [:create],
          callbacks: { 'expected one ACL pattern per entry' => proc do |entries|
            entries.all? { |entry| Haproxy::Cookbook::DataFile.record?(entry) }
          end }

action_class do
  include Haproxy::Cookbook::DataFile
end

action :create do
  write_data_file('acl', new_resource.entries.map { |entry| "#{entry}\n" }.join)
end

action :delete do
  file data_file_path('acl') do
    action :delete
  end
end
