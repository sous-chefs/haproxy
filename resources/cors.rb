# frozen_string_literal: true

provides :haproxy_cors
unified_mode true
use '_partial/_config_file'
use '_partial/_http_policy'

property :origins, Array, required: [:create], callbacks: {
  'must contain exact HTTP or HTTPS origins' => proc do |values|
    !values.empty? && values.all? { |v| v.is_a?(String) && v.match?(%r{\Ahttps?://[A-Za-z0-9.-]+(?::[0-9]+)?\z}) }
  end,
}
property :allow_methods, Array, default: %w(GET HEAD POST), callbacks: {
  'must contain HTTP methods' => proc { |values| !values.empty? && values.all? { |v| v.is_a?(String) && v.match?(/\A[A-Z]+\z/) } },
}
property :allow_headers, Array, default: [], callbacks: {
  'must contain header names' => proc { |values| values.all? { |v| v.is_a?(String) && v.match?(/\A[A-Za-z0-9_-]+\z/) } },
}
property :allow_credentials, [true, false], default: false
property :max_age, Integer, default: 600, callbacks: { 'must be nonnegative' => proc { |value| value >= 0 } }

action_class do
  include Haproxy::Cookbook::ResourceHelpers
  include Haproxy::Cookbook::HttpPolicy
end

action :create do
  origins = new_resource.origins.uniq.join(' ')
  methods = new_resource.allow_methods.uniq.join(',')
  headers = new_resource.allow_headers.uniq.join(',')
  preflight = "http-request return status 204 hdr Access-Control-Allow-Methods #{methods} hdr Access-Control-Max-Age #{new_resource.max_age}"
  preflight << " hdr Access-Control-Allow-Headers #{headers}" unless headers.empty?
  allowed = '{ var(txn.chef_cors_origin) -m found }'
  directives = [
    "http-request set-var(txn.chef_cors_origin) req.hdr(Origin) if { req.hdr_cnt(Origin) eq 1 } { req.hdr(Origin) -m str #{origins} }",
    "#{preflight} if METH_OPTIONS { req.hdr(Access-Control-Request-Method) -m found } #{allowed}",
    'http-after-response add-header Vary Origin',
    'http-after-response del-header Access-Control-Allow-Origin',
    'http-after-response del-header Access-Control-Allow-Credentials',
    "http-after-response set-header Access-Control-Allow-Origin %[var(txn.chef_cors_origin)] if #{allowed}",
  ]
  directives << "http-after-response set-header Access-Control-Allow-Credentials true if #{allowed}" if new_resource.allow_credentials
  add_policy(:cors, directives)
end

action :delete do
  delete_policy(:cors)
end
