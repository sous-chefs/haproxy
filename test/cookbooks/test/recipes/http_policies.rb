# frozen_string_literal: true

apt_update if platform_family?('debian')
haproxy_install 'package'

haproxy_config_global 'global' do
  daemon false
  stats({})
end

haproxy_config_defaults 'defaults' do
  mode 'http'
  option ['httplog']
end

haproxy_frontend 'rate' do
  bind '127.0.0.1:8101'
  http_request 'return status 200'
end

haproxy_rate_limit 'api' do
  frontend 'rate'
  requests 2
  period '30s'
end

haproxy_frontend 'web' do
  bind '127.0.0.1:8102'
  acl ['health path /health', 'old path /old']
end

haproxy_redirect 'renamed' do
  frontend 'web'
  location '/new'
  if_acl 'old'
  code 302
end

haproxy_maintenance 'deployment' do
  frontend 'web'
  bypass_acl 'health'
  retry_after 120
end

haproxy_redirect 'upgrade' do
  frontend 'web'
end

haproxy_frontend 'cors' do
  bind '127.0.0.1:8103'
  http_request 'return status 200'
end

haproxy_cors 'apps' do
  frontend 'cors'
  origins ['https://app.example.com', 'https://site.example.com']
  allow_methods %w(GET PUT)
  allow_headers %w(Content-Type X-Request-ID)
  allow_credentials true
end

haproxy_rate_limit 'per-host' do
  frontend 'cors'
  key :host
  requests 100
end

haproxy_service 'haproxy' do
  action %i(create enable start)
end
