# frozen_string_literal: true

require 'spec_helper'

describe 'HAProxy TCP rules' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_frontend, :haproxy_backend

  recipe do
    haproxy_frontend 'edge' do
      mode 'tcp'
      stick_table 'type ip size 10k expire 1m store conn_rate(10s)'
      tcp_request 'connection track-sc0 src'
    end
    haproxy_frontend 'edge' do
      tcp_request ['inspect-delay 5s', 'content accept if { req.ssl_hello_type 1 }']
      use_backend ['tls if { req.ssl_sni -i example.com }']
    end
    haproxy_backend 'tls' do
      mode 'tcp'
      stick_table 'type ip size 10k expire 30m'
      stick 'on src'
      option ['tcp-check']
      tcp_check ['connect', 'expect string READY']
      tcp_response ['inspect-delay 2s', 'content accept']
    end
  end

  it 'tracks requests and inspects content before switching backends' do
    is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(/stick-table type ip size 10k expire 1m store conn_rate\(10s\)\s+tcp-request connection track-sc0 src\s+tcp-request inspect-delay 5s\s+tcp-request content accept .*?\s+use_backend tls/)
  end

  it 'preserves check order and renders response inspection rules' do
    is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(/tcp-check connect\s+tcp-check expect string READY\s+tcp-response inspect-delay 2s\s+tcp-response content accept/)
  end

  it 'configures server persistence in the backend' do
    is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(/backend tls\s+mode tcp\s+stick-table type ip size 10k expire 30m.*?stick on src/m)
  end
end
