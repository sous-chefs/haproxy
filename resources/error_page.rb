# frozen_string_literal: true

provides :haproxy_error_page
unified_mode true

use '_partial/_data_file'

error_reasons = {
  400 => 'Bad Request',
  403 => 'Forbidden',
  404 => 'Not Found',
  408 => 'Request Timeout',
  410 => 'Gone',
  425 => 'Too Early',
  429 => 'Too Many Requests',
  500 => 'Internal Server Error',
  501 => 'Not Implemented',
  502 => 'Bad Gateway',
  503 => 'Service Unavailable',
  504 => 'Gateway Timeout',
}.freeze

property :status, Integer, required: [:create], equal_to: error_reasons.keys
property :body, String, required: [:create]
property :content_type, String, default: 'text/html; charset=utf-8', regex: %r{\A[\w.+-]+/[\w.+-]+(?:;[ -~]+)?\z}

action_class do
  include Haproxy::Cookbook::DataFile
end

action :create do
  response = [
    "HTTP/1.1 #{new_resource.status} #{error_reasons.fetch(new_resource.status)}",
    'Cache-Control: no-cache',
    'Connection: close',
    "Content-Type: #{new_resource.content_type}",
    "Content-Length: #{new_resource.body.bytesize}",
    '',
    new_resource.body,
  ].join("\r\n")

  write_data_file('http', response)
end

action :delete do
  file data_file_path('http') do
    action :delete
  end
end
