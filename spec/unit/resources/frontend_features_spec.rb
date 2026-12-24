# frozen_string_literal: true

require 'spec_helper'

describe 'HAProxy frontend features' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_config_defaults, :haproxy_frontend, :haproxy_prometheus, :haproxy_tls_profile, :haproxy_logging, :haproxy_compression

  context 'metrics frontend' do
    recipe do
      haproxy_prometheus 'metrics'
      haproxy_prometheus 'custom' do
        bind '127.0.0.1:9080'
        path '/stats'
      end
    end

    it 'exposes only the requested path, on loopback by default' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(%r{frontend metrics\s+mode http\s+bind 127.0.0.1:8405\s+http-request use-service prometheus-exporter if \{ path /metrics \}\s+http-request deny})
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(%r{bind 127.0.0.1:9080\s+http-request use-service prometheus-exporter if \{ path /stats \}})
    end
  end

  context 'HTTP settings' do
    recipe do
      haproxy_frontend 'edge' do
        mode 'http'
        bind ['*:80', '*:443 ssl crt /etc/haproxy/web.pem']
        extra_options 'timeout client' => '30s'
      end
      haproxy_frontend 'api' do
        bind '*:8443 ssl crt-list /etc/haproxy/api.list'
      end
      haproxy_tls_profile 'modern' do
        frontends %w(edge api)
        alpn %w(h2 http/1.1)
      end
      haproxy_compression 'edge' do
        types %w(text/plain application/json)
        offload true
      end
      haproxy_logging 'edge' do
        request_id_header 'X-Request-ID'
      end
    end

    it 'shares a TLS profile without changing plain HTTP binds' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(%r{bind \*:80\s+bind \*:443 ssl crt /etc/haproxy/web.pem ssl-min-ver TLSv1.2 alpn h2,http/1.1})
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('bind *:8443 ssl crt-list /etc/haproxy/api.list ssl-min-ver TLSv1.2 alpn h2,http/1.1')
    end

    it 'preserves unrelated settings' do
      %w(gzip offload).each do |value|
        is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(value)
      end
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('compression type text/plain application/json')
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('timeout client 30s')
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('unique-id-header X-Request-ID')
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('"status":%ST')
    end
  end

  context 'removing optional settings' do
    recipe do
      haproxy_frontend 'web' do
        mode 'http'
        bind '*:443 ssl crt /web.pem'
      end
      haproxy_tls_profile 'web' do
        frontends ['web']
      end
      haproxy_logging 'web' do
        format '%ci %cp'
      end
      haproxy_compression 'web'
      haproxy_prometheus 'metrics'
      haproxy_compression('web') { action :delete }
      haproxy_tls_profile('web') { action :delete }
      haproxy_logging('web') { action :delete }
      haproxy_prometheus('metrics') { action :delete }
    end

    it 'keeps the original frontend intact' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('bind *:443 ssl crt /web.pem')
      is_expected.not_to render_file('/etc/haproxy/haproxy.cfg').with_content(/compression |log-format |ssl-min-ver |frontend metrics/)
    end
  end

  context 'invalid targets' do
    recipe do
      haproxy_frontend 'http'
      haproxy_tls_profile 'shared' do
        frontends ['http']
      end
    end

    it 'rejects TLS profiles applied to cleartext listeners' do
      expect { chef_run }.to raise_error(ArgumentError, /No TLS binding/)
    end
  end

  context 'missing settings' do
    recipe do
      haproxy_prometheus('missing') { action :delete }
      haproxy_tls_profile('missing') { action :delete }
      haproxy_compression('missing') { action :delete }
      haproxy_logging('missing') { action :delete }
    end

    it 'does not create an empty configuration' do
      is_expected.not_to create_template('/etc/haproxy/haproxy.cfg')
    end
  end

  context 'inherited TCP mode' do
    recipe do
      haproxy_config_defaults('defaults') { mode 'tcp' }
      haproxy_frontend 'tcp'
      haproxy_compression 'tcp'
    end

    it 'rejects HTTP compression in TCP mode' do
      expect { chef_run }.to raise_error(ArgumentError, /Compression requires HTTP mode/)
    end
  end

  context 'explicit modern TLS cipher lists' do
    recipe do
      haproxy_frontend('edge') { bind ':443 ssl crt /etc/haproxy/web.pem' }
      haproxy_tls_profile 'custom' do
        frontends ['edge']
        ciphers 'ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-CHACHA20-POLY1305'
        ciphersuites 'TLS_AES_256_GCM_SHA384'
      end
    end

    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('ciphers ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-CHACHA20-POLY1305 ciphersuites TLS_AES_256_GCM_SHA384') }
  end

  { ciphers: 'ALL:@SECLEVEL=0', ciphersuites: 'TLS_AES_256_GCM_SHA384:unknown', minimum_version: 'TLSv1.1' }.each do |key, value|
    context "unsupported #{key}" do
      recipe do
        haproxy_tls_profile 'custom' do
          frontends ['edge']
          public_send(key, value)
        end
      end

      it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed) }
    end
  end
end
