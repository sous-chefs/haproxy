# frozen_string_literal: true

require 'spec_helper'

describe 'HAProxy maintenance and redirect rules' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_frontend, :haproxy_redirect, :haproxy_maintenance

  context 'with named conditions' do
    recipe do
      haproxy_frontend 'web' do
        mode 'http'
        acl ['health path /health', 'old hdr(host) -i old.example.com']
      end
      haproxy_maintenance 'upgrade' do
        frontend 'web'
        retry_after 90
        bypass_acl 'health'
      end
      haproxy_redirect 'canonical' do
        frontend 'web'
        prefix 'https://www.example.com'
        code 308
        if_acl 'old'
      end
      haproxy_redirect 'https' do
        frontend 'web'
      end
    end

    it 'evaluates maintenance and redirects in recipe order' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content(%r{http-request return status 503 hdr Retry-After 90 unless health\s+http-request redirect prefix https://www.example.com code 308 if old\s+http-request redirect scheme https code 301 if !\{ ssl_fc \}})
    end
  end

  context 'changing and removing policies with the same name' do
    recipe do
      haproxy_frontend 'web'
      haproxy_redirect 'status' do
        frontend 'web'
        location '/original'
      end
      haproxy_maintenance 'status' do
        frontend 'web'
      end
      haproxy_redirect 'status' do
        frontend 'web'
        location '/status'
        code 302
      end
      haproxy_maintenance 'status' do
        frontend 'web'
        action :delete
      end
    end

    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('http-request redirect location /status code 302') }
    it { is_expected.not_to render_file('/etc/haproxy/haproxy.cfg').with_content(%r{/original|status 503}) }
  end

  context 'with incompatible targets' do
    recipe do
      haproxy_frontend 'web'
      haproxy_redirect 'invalid' do
        frontend 'web'
        location '/other'
        prefix 'https://www.example.com'
      end
    end

    it 'requires a single target' do
      expect { chef_run }.to raise_error(ArgumentError, /prefix or location/)
    end
  end

  context 'with line breaks in a location' do
    recipe do
      haproxy_frontend 'web'
      haproxy_redirect 'invalid' do
        frontend 'web'
        location "/bad\npath"
      end
    end

    it 'rejects malformed locations' do
      expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /location/)
    end
  end

  context 'with a missing frontend' do
    recipe do
      haproxy_maintenance 'upgrade' do
        frontend 'missing'
      end
    end

    it 'does not implicitly expose a listener' do
      expect { chef_run }.to raise_error(ArgumentError, /Declare haproxy_frontend/)
    end
  end

  context 'with a TCP frontend' do
    recipe do
      haproxy_frontend 'web' do
        mode 'tcp'
      end
      haproxy_redirect 'upgrade' do
        frontend 'web'
      end
    end

    it 'rejects HTTP rules' do
      expect { chef_run }.to raise_error(ArgumentError, /HTTP frontend/)
    end
  end

  context 'removing a missing redirect' do
    recipe do
      haproxy_redirect 'old' do
        frontend 'missing'
        action :delete
      end
    end

    it { is_expected.not_to create_template('/etc/haproxy/haproxy.cfg') }
  end
end
