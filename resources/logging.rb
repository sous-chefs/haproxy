# frozen_string_literal: true

provides :haproxy_logging
unified_mode true
use '_partial/_config_file'
use '_partial/_frontend_settings'

property :format, String, regex: /\A[^'\r\n]+\z/
property :request_id_header, String, regex: /\A[a-zA-Z0-9-]+\z/

action :create do
  frontend = target_frontend(new_resource.name)
  directives = []
  if new_resource.request_id_header
    raise ArgumentError, 'Request ID headers require HTTP mode' unless http_frontend?(frontend)

    directives << 'unique-id-format %ci:%cp_%fi:%fp_%Ts_%rt:%pid'
    directives << "unique-id-header #{new_resource.request_id_header}"
  end
  format = new_resource.format || '{"client":"%ci","frontend":"%ft","status":%ST,"bytes":%B}'
  directives << "log-format '#{format}'"
  frontend['logging'] = directives
end

action :delete do
  haproxy_config_resource&.variables&.dig('frontend', new_resource.name)&.delete('logging')
end
