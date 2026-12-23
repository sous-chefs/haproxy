# frozen_string_literal: true

title 'Frontend & Backend should be configurable'

include_controls 'haproxy-common'

describe package('haproxy') do
  it { should be_installed }
end

cfg_content = [
  'global',
  '  user haproxy',
  '  group haproxy',
  '  log /dev/log local0',
  '  log-tag WARDEN',
  '  chroot /var/lib/haproxy',
  '  daemon',
  '  quiet',
  '  stats socket /var/lib/haproxy/stats level admin',
  '  maxconn 256',
  '  pidfile /var/run/haproxy\.pid',
  '  tune\.bufsize 262144',
  '  ssl-default-bind-options ssl-min-ver TLSv1\.2',
  '  ssl-default-server-options ssl-min-ver TLSv1\.2',
  '',
  '',
  'defaults',
  '  timeout connect 5000ms',
  '  timeout client 5000ms',
  '  timeout server 5000ms',
  '  log global',
  '  mode http',
  '  balance roundrobin',
  '  option httplog',
  '  option dontlognull',
  '  option redispatch',
  '  option tcplog',
  '  retries 5',
  '',
  '',
  'frontend http-in',
  '  default_backend servers',
  '  bind \*:80',
  '  bind \*:8181',
  '  http-request set-header X-Route web',
  '  redirect prefix http://www\.bar\.com code 301 if \{ hdr\(host\) -i foo\.com \}',
  '  redirect prefix http://www\.bar\.com code 301 if \{ hdr\(host\) -i www\.foo\.com \}',
  '',
  '',
  'frontend tcp-in',
  '  mode tcp',
  '  default_backend tcp-servers',
  '  bind \*:3307',
  '  tcp-request connection accept',
  '',
  '',
  'frontend multiport',
  '  default_backend servers',
  '  bind \*:8080',
  '  bind 0\.0\.0\.0:8081',
  '  bind 0\.0\.0\.0:8180',
  '',
  '',
  'backend servers',
  '  balance leastconn',
  '  default-server inter 3s fall 2 rise 2',
  '  server server1 127\.0\.0\.1:8000 maxconn 32',
  '  http-response del-header Server',
  '',
  '',
  'backend tcp-servers',
  '  mode tcp',
  '  stick-table type ip size 10k expire 30m',
  '  server server2 127\.0\.0\.1:3306 maxconn 32 check',
  '  option tcp-check',
  '  stick on src',
  '  tcp-check connect',
  '  tcp-response content accept',
]

describe file('/etc/haproxy/haproxy.cfg') do
  its('content') { should match(/#{cfg_content.join('\n')}/) }
end
