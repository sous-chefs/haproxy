# frozen_string_literal: true

require 'spec_helper'

describe 'haproxy_server_state' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_config_global, :haproxy_config_defaults, :haproxy_server_state, :haproxy_service

  context 'on a managed reload' do
    recipe do
      haproxy_config_global 'global'
      haproxy_config_defaults 'defaults'
      haproxy_server_state '/run/servers.state' do
        socket_path '/run/ops.sock'
      end
      haproxy_service 'main' do
        config_test false
        action :reload
      end
    end

    it 'enables the state file and takes a snapshot for reload' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('server-state-file /run/servers.state')
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('load-server-state-from-file global')
      snapshot = chef_run.resource_collection.detect { |r| r.to_s == 'file[/run/servers.state]' }
      expect(snapshot).to have_attributes(action: [:create], mode: '0600', sensitive: true, atomic_update: true)
      service = chef_run.resource_collection.detect { |r| r.to_s == 'systemd_unit[haproxy.service]' }
      expect(service.action).to eq([:reload])
    end
  end

  context 'on an initial start' do
    recipe do
      haproxy_config_global 'global'
      haproxy_config_defaults 'defaults'
      haproxy_server_state '/run/servers.state'
      haproxy_service 'main' do
        config_test false
        action :start
      end
    end

    it { is_expected.not_to create_file('/run/servers.state') }
  end

  context 'removing the state directives' do
    recipe do
      haproxy_config_global 'global'
      haproxy_config_defaults 'defaults'
      haproxy_server_state '/run/servers.state'
      haproxy_server_state '/run/servers.state' do
        action :delete
      end
    end

    it { is_expected.not_to render_file('/etc/haproxy/haproxy.cfg').with_content('server-state-file') }
    it { is_expected.not_to render_file('/etc/haproxy/haproxy.cfg').with_content('load-server-state-from-file') }
  end

  context 'saving over the configuration' do
    recipe do
      haproxy_server_state '/etc/haproxy/haproxy.cfg' do
        action :save
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /separate from the configuration/) }
  end

  context 'without config sections' do
    recipe do
      haproxy_server_state '/run/servers.state'
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /global and defaults/) }
  end
end
