# frozen_string_literal: true

provides :haproxy_tls_profile
unified_mode true
use '_partial/_config_file'
use '_partial/_frontend_settings'

property :frontends, Array, required: [:create], callbacks: { 'must name one or more frontends' => proc { |v| !v.empty? && v.all? { |s| s.is_a?(String) && !s.empty? } } }
property :minimum_version, String, equal_to: %w(TLSv1.2 TLSv1.3), default: 'TLSv1.2'
property :alpn, Array, default: [], callbacks: { 'must contain protocol names' => proc { |v| v.all? { |s| s.is_a?(String) && s.match?(%r{\A[\w./-]+\z}) } } }
property :ciphers, String, regex: /\A[^\s#]+\z/
property :ciphersuites, String, regex: /\A[^\s#]+\z/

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
