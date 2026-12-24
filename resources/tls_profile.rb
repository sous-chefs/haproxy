# frozen_string_literal: true

provides :haproxy_tls_profile
unified_mode true
use '_partial/_config_file'
use '_partial/_frontend_settings'

property :frontends, Array, required: [:create], callbacks: { 'must name one or more frontends' => proc { |v| !v.empty? && v.all? { |s| s.is_a?(String) && !s.empty? } } }
property :minimum_version, String, equal_to: %w(TLSv1.2 TLSv1.3), default: 'TLSv1.2'
property :alpn, Array, default: [], callbacks: { 'must contain protocol names' => proc { |v| v.all? { |s| s.is_a?(String) && s.match?(%r{\A[\w./-]+\z}) } } }
modern_ciphers = %w(
  ECDHE-ECDSA-AES128-GCM-SHA256 ECDHE-RSA-AES128-GCM-SHA256
  ECDHE-ECDSA-AES256-GCM-SHA384 ECDHE-RSA-AES256-GCM-SHA384
  ECDHE-ECDSA-CHACHA20-POLY1305 ECDHE-RSA-CHACHA20-POLY1305
).freeze
modern_suites = %w(TLS_AES_128_GCM_SHA256 TLS_AES_256_GCM_SHA384 TLS_CHACHA20_POLY1305_SHA256).freeze
property :ciphers, String, callbacks: {
  'use a colon-separated list of supported TLS 1.2 ciphers' => proc { |v| !v.empty? && (v.split(':', -1) - modern_ciphers).empty? },
}
property :ciphersuites, String, callbacks: {
  'use a colon-separated list of supported TLS 1.3 suites' => proc { |v| !v.empty? && (v.split(':', -1) - modern_suites).empty? },
}

action :create do
  options = ["ssl-min-ver #{new_resource.minimum_version}"]
  options << "alpn #{new_resource.alpn.join(',')}" unless new_resource.alpn.empty?
  options << "ciphers #{new_resource.ciphers}" if new_resource.ciphers
  options << "ciphersuites #{new_resource.ciphersuites}" if new_resource.ciphersuites
  new_resource.frontends.each do |name|
    frontend = target_frontend(name)
    raise ArgumentError, "No TLS binding on #{name}" unless frontend['bind'].any? { |line| line.split.include?('ssl') }
    raise ArgumentError, "Conflicting TLS profiles on #{name}" if frontend['tls_profile'] && frontend['tls_profile']['name'] != new_resource.name

    frontend['tls_profile'] = { 'name' => new_resource.name, 'options' => options.join(' ') }
  end
end

action :delete do
  haproxy_config_resource&.variables&.fetch('frontend', nil)&.each_value do |frontend|
    frontend.delete('tls_profile') if frontend.dig('tls_profile', 'name') == new_resource.name
  end
end
