# frozen_string_literal: true

provides :haproxy_map
unified_mode true

use '_partial/_data_file'

property :entries, Hash,
          required: [:create],
          callbacks: { 'expected single-token keys and single-line values' => proc do |entries|
            entries.all? do |key, value|
              Haproxy::Cookbook::DataFile.record?(key) && !key.match?(/\s/) && Haproxy::Cookbook::DataFile.record?(value)
            end
          end }

action_class do
  include Haproxy::Cookbook::DataFile
end

action :create do
  write_data_file('map', new_resource.entries.map { |key, value| "#{key} #{value}\n" }.join)
end

action :delete do
  file data_file_path('map') do
    action :delete
  end
end
