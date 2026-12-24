# frozen_string_literal: true

require 'spec_helper'

describe 'HAProxy CORS' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_frontend, :haproxy_cors, :haproxy_rate_limit

  context 'with exact origins' do
    recipe do
      haproxy_frontend 'web'
      haproxy_cors 'apps' do
        frontend 'web'
        origins ['https://app.example.com', 'http://localhost:3000']
      end
    end

    it 'captures only a single allowlisted Origin header' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('req.hdr(Origin) if { req.hdr_cnt(Origin) eq 1 } { req.hdr(Origin) -m str https://app.example.com http://localhost:3000 }')
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('http-after-response add-header Vary Origin')
      is_expected.not_to render_file('/etc/haproxy/haproxy.cfg').with_content('set-header Access-Control-Allow-Credentials')
    end

    it 'responds locally to preflight requests' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('http-request return status 204 hdr Access-Control-Allow-Methods GET,HEAD,POST hdr Access-Control-Max-Age 600 if METH_OPTIONS')
    end
  end

  context 'with a wildcard origin' do
    recipe do
      haproxy_frontend 'web'
      haproxy_cors 'apps' do
        frontend 'web'
        origins ['*']
        allow_credentials true
      end
    end

    it 'requires an explicit origin' do
      expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /origins/)
    end
  end

  context 'when declaring two distinct allowlists on the same frontend' do
    recipe do
      haproxy_frontend 'web'
      %w(one two).each do |site|
        haproxy_cors site do
          frontend 'web'
          origins ["https://#{site}.example.com"]
        end
      end
    end

    it 'rejects conflicting policies' do
      expect { chef_run }.to raise_error(ArgumentError, /Only one CORS policy/)
    end
  end

  context 'deleting CORS leaves rate limits intact' do
    recipe do
      haproxy_frontend 'web'
      haproxy_rate_limit 'api' do
        frontend 'web'
        requests 10
      end
      haproxy_cors 'api' do
        frontend 'web'
        origins ['https://app.example.com']
        allow_credentials true
      end
      haproxy_cors 'api' do
        frontend 'web'
        action :delete
      end
    end

    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('http-request track-sc0 src') }
    it { is_expected.not_to render_file('/etc/haproxy/haproxy.cfg').with_content('Access-Control-Allow-Origin') }
  end
end
