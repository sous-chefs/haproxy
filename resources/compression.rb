# frozen_string_literal: true

provides :haproxy_compression
unified_mode true
use '_partial/_config_file'
use '_partial/_frontend_settings'

property :algorithm, String, equal_to: %w(gzip deflate raw-deflate identity), default: 'gzip'
property :types, Array, default: %w(text/html text/plain text/css application/javascript application/json),
                        callbacks: { 'must contain MIME types' => proc { |v| !v.empty? && v.all? { |s| s.is_a?(String) && s.match?(%r{\A[\w.+-]+/[\w.+-]+\z}) } } }
property :offload, [true, false], default: false

action :create do
  frontend = target_frontend(new_resource.name)
  raise ArgumentError, 'Compression requires HTTP mode' unless http_frontend?(frontend)

  directives = ["compression algo #{new_resource.algorithm}", "compression type #{new_resource.types.uniq.join(' ')}"]
  directives << 'compression offload' if new_resource.offload
  frontend['compression'] = directives
end

action :delete do
  haproxy_config_resource&.variables&.dig('frontend', new_resource.name)&.delete('compression')
end
