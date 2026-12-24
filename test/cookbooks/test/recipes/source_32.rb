# frozen_string_literal: true

apt_update

# renovate: datasource=endoflife-date depName=haproxy versioning=semver
version = '3.2.28'

haproxy_install 'source' do
  source_url "https://www.haproxy.org/download/#{version.to_f}/src/haproxy-#{version}.tar.gz"
  source_checksum '56d08f65cfa756e95e8b64b76e28bdd5163c52d8a633dfa6a553f641e575698e'
  source_version version
  use_libcrypt true
  use_pcre true
  use_openssl true
  use_zlib true
  use_promex true
  use_linux_tproxy true
  use_linux_splice true
end

haproxy_config_global ''

haproxy_config_defaults ''

haproxy_prometheus 'metrics'

cookbook_file '/etc/haproxy/example.com.pem' do
  sensitive true
  mode '0600'
end

haproxy_frontend 'secure' do
  mode 'http'
  bind '127.0.0.1:8443 ssl crt /etc/haproxy/example.com.pem'
  http_request 'return status 200 content-type text/plain string healthy'
end

haproxy_tls_profile 'modern' do
  frontends ['secure']
  alpn %w(h2 http/1.1)
end

haproxy_compression 'secure'

haproxy_logging 'secure' do
  request_id_header 'X-Request-ID'
end

haproxy_service 'haproxy' do
  action :create
  delayed_action %i(enable start)
end
