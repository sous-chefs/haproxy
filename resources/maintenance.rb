# frozen_string_literal: true

provides :haproxy_maintenance
unified_mode true
use '_partial/_config_file'
use '_partial/_http_policy'

property :retry_after, Integer, default: 60, callbacks: { 'must be nonnegative' => proc { |value| value >= 0 } }
property :bypass_acl, String, regex: /\A[A-Za-z0-9_.:-]+\z/

action_class do
  include Haproxy::Cookbook::ResourceHelpers
  include Haproxy::Cookbook::HttpPolicy
end

action :create do
  condition = " unless #{new_resource.bypass_acl}" if new_resource.bypass_acl
  add_policy(:maintenance, ["http-request return status 503 hdr Retry-After #{new_resource.retry_after}#{condition}"])
end

action :delete do
  delete_policy(:maintenance)
end
