# frozen_string_literal: true

include_recipe 'test::config_2'

haproxy_listen 'admin' do
  bind '0.0.0.0:1337'
  mode 'http'
  stats uri: '/',
        realm: 'Haproxy-Statistics',
        auth: 'user:pwd'
  extra_options('http-request deny if restricted_page' => '!network_allowed')
end

haproxy_acl 'acls for listen' do
  section 'listen'
  section_name 'admin'
  acl ['network_allowed src 127.0.0.1']
end

haproxy_acl 'restricted_page path_beg /' do
  section 'listen'
  section_name 'admin'
end

haproxy_map 'routes' do
  entries('/restricted' => 'restricted')
end

haproxy_acl_file 'local' do
  entries %w(127.0.0.1/32 ::1/128)
end

cookbook_file '/etc/haproxy/example.com.pem' do
  mode '0600'
  sensitive true
end

haproxy_crt_list 'public' do
  entries ['/etc/haproxy/example.com.pem']
end

haproxy_frontend 'mapped' do
  mode 'http'
  bind '127.0.0.1:8443 ssl crt-list /etc/haproxy/public.crt-list'
  acl ['local_client src -f /etc/haproxy/local.acl']
  use_backend ['%[path,map(/etc/haproxy/routes.map,rrhost)] if local_client']
end

haproxy_error_page 'restricted' do
  status 403
  content_type 'text/plain'
  body 'This route is restricted.'
end

haproxy_backend 'restricted' do
  extra_options 'errorfile' => '403 /etc/haproxy/restricted.http'
  mode 'http'
  http_request 'deny'
end
