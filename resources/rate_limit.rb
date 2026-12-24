# frozen_string_literal: true

provides :haproxy_rate_limit
unified_mode true
use '_partial/_config_file'
use '_partial/_http_policy'

property :requests, Integer, required: [:create], callbacks: { 'must be positive' => proc(&:positive?) }
property :period, String, default: '10s', regex: /\A[1-9]\d*(ms|s|m|h)\z/
property :table_size, String, default: '100k', regex: /\A[1-9]\d*[kKmM]?\z/
property :response_code, Integer, default: 429, equal_to: [403, 429, 503]
property :key, Symbol, default: :source_ip, equal_to: [:source_ip, :host]

action_class do
  include Haproxy::Cookbook::ResourceHelpers
  include Haproxy::Cookbook::HttpPolicy
end

action :create do
  type, sample = new_resource.key == :host ? ['string len 255', 'req.hdr(host),lower'] : %w(ipv6 src)
  period = new_resource.period
  add_policy(:rate_limit, [
               "stick-table type #{type} size #{new_resource.table_size} expire #{period} store http_req_rate(#{period})",
               "http-request track-sc0 #{sample}",
               "http-request deny deny_status #{new_resource.response_code} if { sc_http_req_rate(0) gt #{new_resource.requests} }",
             ])
end

action :delete do
  delete_policy(:rate_limit)
end
