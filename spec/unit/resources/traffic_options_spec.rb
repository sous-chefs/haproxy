# frozen_string_literal: true

require 'spec_helper'

describe 'HAProxy traffic settings' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_listen, :haproxy_frontend, :haproxy_backend

  context 'listener' do
    recipe do
      haproxy_listen 'admin' do
        bind %w(127.0.0.1:8080 127.0.0.1:8081)
        maxconn 23
        http_response ['del-header Server', 'set-header X-App Admin']
      end
    end

    it 'applies maxconn without explicit mode and preserves binds and response order' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(/bind 127.0.0.1:8080\s+bind 127.0.0.1:8081\s+maxconn 23\s+http-response del-header Server\s+http-response set-header X-App Admin/)
    end
  end

  context 'frontend' do
    recipe do
      haproxy_frontend 'web' do
        bind %w(*:8080 *:8081)
        http_request ['del-header X-Route', 'set-header X-Route web']
        http_response 'del-header Server'
      end
      haproxy_frontend 'web' do
        use_backend ['public if { path_beg /public }']
      end
    end

    it 'keeps explicit bindings and evaluates request rules before backend selection' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(/bind \*:8080\s+bind \*:8081\s+http-request del-header X-Route\s+http-request set-header X-Route web.*use_backend public/m)
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('http-response del-header Server')
      is_expected.not_to render_file('/etc/haproxy/haproxy.cfg').with_content('bind 0.0.0.0:80')
    end
  end

  context 'backend' do
    recipe do
      haproxy_backend 'web' do
        mode 'http'
        balance 'leastconn'
        default_server 'inter 3s fall 2 rise 2'
        server_template 'app 2 127.0.0.1:8080 check'
        server 'backup 127.0.0.1:8081 backup'
        option ['httpchk']
        http_check ['send meth GET uri /status', 'expect status 200']
        http_request 'set-header X-Route web'
        http_response ['del-header Server', 'del-header X-Debug']
      end
    end

    it 'places balancing and defaults before server templates and literal servers' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(/balance leastconn\s+default-server inter 3s fall 2 rise 2\s+server-template app 2 127.0.0.1:8080 check\s+server backup/)
    end

    it 'preserves ordered checks and HTTP rules' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(%r{option httpchk\s+http-check send meth GET uri /status\s+http-check expect status 200})
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(/http-request set-header X-Route web\s+http-response del-header Server\s+http-response del-header X-Debug/)
    end
  end
end
