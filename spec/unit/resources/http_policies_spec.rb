# frozen_string_literal: true

require 'spec_helper'

describe 'HAProxy HTTP policies' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_frontend, :haproxy_rate_limit

  context 'with a managed rate limit' do
    recipe do
      haproxy_frontend 'edge' do
        mode 'http'
        http_request 'set-header X-Edge yes'
        use_backend ['app if online']
      end
      haproxy_rate_limit 'api' do
        frontend 'edge'
        requests 150
        period '10s'
        table_size '50k'
        response_code 403
      end
    end

    it 'tracks requests before rejecting excess traffic and selecting a backend' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(/stick-table type ipv6 size 50k expire 10s store http_req_rate\(10s\)\s+http-request track-sc0 src\s+http-request deny deny_status 403 if \{ sc_http_req_rate\(0\) gt 150 \}\s+http-request set-header X-Edge yes\s+use_backend app if online/)
    end
  end

  context 'with defaults' do
    recipe do
      haproxy_frontend 'edge'
      haproxy_rate_limit 'api' do
        frontend 'edge'
        requests 20
      end
    end

    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('deny deny_status 429 if { sc_http_req_rate(0) gt 20 }') }
  end

  context 'with a user-managed table' do
    recipe do
      haproxy_frontend 'edge' do
        stick_table 'type ip size 1m store gpc0'
      end
      haproxy_rate_limit 'api' do
        frontend 'edge'
        requests 10
      end
    end

    it 'preserves existing tables' do
      expect { chef_run }.to raise_error(ArgumentError, /stick table/)
    end
  end

  context 'with an invalid period' do
    recipe do
      haproxy_frontend 'edge'
      haproxy_rate_limit 'api' do
        frontend 'edge'
        requests 10
        period '0s'
      end
    end

    it 'rejects a zero duration' do
      expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /period/)
    end
  end

  context 'deleting an existing limit' do
    recipe do
      haproxy_frontend 'edge' do
        http_request 'set-header X-Edge yes'
      end
      haproxy_rate_limit 'app' do
        frontend 'edge'
        requests 20
      end
      haproxy_rate_limit 'app' do
        frontend 'edge'
        action :delete
      end
    end

    it { is_expected.not_to render_file('/etc/haproxy/haproxy.cfg').with_content(/stick-table|track-sc0|deny_status/) }
    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('set-header X-Edge yes') }
  end

  context 'deleting from an absent frontend' do
    recipe do
      haproxy_rate_limit 'absent' do
        frontend 'absent'
        action :delete
      end
    end

    it { is_expected.not_to create_template('/etc/haproxy/haproxy.cfg') }
  end
  context 'limiting by host' do
    recipe do
      haproxy_frontend 'edge'
      haproxy_rate_limit 'sites' do
        frontend 'edge'
        key :host
        requests 100
      end
    end

    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('stick-table type string len 255 size 100k') }
    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('track-sc0 req.hdr(host),lower') }
  end
end
