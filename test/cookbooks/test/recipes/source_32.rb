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
  use_linux_tproxy true
  use_linux_splice true
end

haproxy_config_global ''

haproxy_config_defaults ''

haproxy_service 'haproxy' do
  action :create
  delayed_action %i(enable start)
end
