# frozen_string_literal: true

require 'spec_helper'

describe 'HAProxy lookup files' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_map, :haproxy_acl_file, :haproxy_crt_list

  context 'ordered lookups' do
    recipe do
      haproxy_map 'routes' do
        entries('/v2' => 'new', '/' => 'legacy')
      end

      haproxy_acl_file 'clients' do
        entries %w(192.0.2.0/24 2001:db8::/32)
        path '/srv/clients.lst'
        owner 'deploy'
        group 'network'
        mode '0600'
      end

      haproxy_crt_list 'public' do
        entries ['/certs/default.pem', '/certs/web.pem [alpn h2,http/1.1] www.example.com']
      end
    end

    it 'writes the map in declaration order and terminates the last record' do
      is_expected.to create_file('/etc/haproxy/routes.map').with(
        content: "/v2 new\n/ legacy\n", owner: 'root', group: 'haproxy', mode: '0640', atomic_update: true
      )
    end

    it 'allows a custom ACL path and ownership' do
      is_expected.to create_file('/srv/clients.lst').with(
        content: "192.0.2.0/24\n2001:db8::/32\n", owner: 'deploy', group: 'network', mode: '0600'
      )
    end

    it 'preserves the default certificate, SSL options and SNI filters' do
      is_expected.to create_file('/etc/haproxy/public.crt-list').with(
        content: "/certs/default.pem\n/certs/web.pem [alpn h2,http/1.1] www.example.com\n"
      )
    end
  end

  context 'removing lookup files' do
    recipe do
      haproxy_map('routes') { action :delete }
      haproxy_acl_file('clients') { action :delete }
      haproxy_crt_list('public') { action :delete }
    end

    it 'only removes each named file without requiring entries' do
      is_expected.to delete_file('/etc/haproxy/routes.map')
      is_expected.to delete_file('/etc/haproxy/clients.acl')
      is_expected.to delete_file('/etc/haproxy/public.crt-list')
      is_expected.not_to create_directory('/etc/haproxy')
    end
  end

  context 'ambiguous map key' do
    recipe do
      haproxy_map('routes') { entries('bad key' => 'backend') }
    end

    it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed) }
  end

  context 'multiple map values in one entry' do
    recipe do
      haproxy_map('routes') { entries('/' => "one\n/secret two") }
    end

    it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed) }
  end

  context 'multiple ACL patterns in one entry' do
    recipe do
      haproxy_acl_file('clients') { entries ["192.0.2.1\n0.0.0.0/0"] }
    end

    it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed) }
  end

  context 'empty certificate list' do
    recipe do
      haproxy_crt_list('public') { entries [] }
    end

    it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed) }
  end

  ['force-tlsv11', 'force-sslv3', 'no-tlsv12', 'ssl-min-ver TLSv1.1', 'ssl-max-ver TLSv1.0'].each do |option|
    context "with unsafe certificate settings #{option}" do
      recipe do
        haproxy_crt_list('public') { entries ["/etc/example.pem [alpn h2 #{option}] example.test"] }
      end

      it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed) }
    end
  end

  context 'with TLS 1.3 required for a certificate' do
    recipe do
      haproxy_crt_list('public') { entries ['/etc/example.pem [ssl-min-ver TLSv1.3] example.test'] }
    end

    it { is_expected.to create_file('/etc/haproxy/public.crt-list') }
  end
end
