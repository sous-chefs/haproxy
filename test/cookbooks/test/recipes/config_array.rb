# frozen_string_literal: true

apt_update

haproxy_install 'package'

directory '/var/lib/haproxy' do
  user 'haproxy'
  group 'haproxy'
  mode '0755'
end

haproxy_config_global '' do
  chroot '/var/lib/haproxy'
  daemon true
  maxconn 256
  log '/dev/log local0'
  log_tag 'WARDEN'
  pidfile '/var/run/haproxy.pid'
  stats socket: '/var/lib/haproxy/stats level admin'
  tuning 'bufsize' => '262144'
end

haproxy_config_defaults 'defaults' do
  mode 'http'
  timeout connect: '5000ms',
          client: '5000ms',
          server: '5000ms'
  haproxy_retries 5
end

haproxy_frontend 'http-in' do
  bind %w(*:80 *:8181)
  http_request 'set-header X-Route web'
  extra_options(
    'redirect' => [
      'prefix http://www.bar.com code 301 if { hdr(host) -i foo.com }',
      'prefix http://www.bar.com code 301 if { hdr(host) -i www.foo.com }',
    ]
  )
  default_backend 'servers'
end

haproxy_frontend 'tcp-in' do
  mode 'tcp'
  bind '*:3307'
  tcp_request 'connection accept'
  default_backend 'tcp-servers'
end

bind_hash = { '*:8080' => '', '0.0.0.0:8081' => '', '0.0.0.0:8180' => '' }

haproxy_frontend 'multiport' do
  bind bind_hash
  default_backend 'servers'
end

haproxy_backend 'servers' do
  balance 'leastconn'
  default_server 'inter 3s fall 2 rise 2'
  http_response 'del-header Server'
  server ['server1 127.0.0.1:8000 maxconn 32']
end

haproxy_backend 'tcp-servers' do
  mode 'tcp'
  stick_table 'type ip size 10k expire 30m'
  stick 'on src'
  option ['tcp-check']
  tcp_check 'connect'
  tcp_response 'content accept'
  server ['server2 127.0.0.1:3306 maxconn 32 check']
end

haproxy_service 'haproxy' do
  action %i(create enable start)
end
