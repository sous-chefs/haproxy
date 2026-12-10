# frozen_string_literal: true

require 'spec_helper'

describe 'haproxy_service' do
  step_into :haproxy_service, :haproxy_config_global
  platform 'ubuntu', '24.04'

  context 'with action :create' do
    recipe do
      haproxy_service 'haproxy' do
        action :create
      end
    end

    it do
      is_expected.to create_file('/etc/default/haproxy').with(
        content: '',
        owner: 'root',
        group: 'root',
        mode: '0644'
      )
    end

    it { is_expected.to create_systemd_unit('haproxy.service') }
  end

  context 'with action :delete' do
    recipe do
      haproxy_service 'haproxy' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/etc/default/haproxy') }
    it { is_expected.to delete_systemd_unit('haproxy.service') }
  end

  context 'with action :start and configuration testing disabled' do
    recipe do
      haproxy_service 'haproxy' do
        config_test false
        action :start
      end
    end

    it { is_expected.to start_systemd_unit('haproxy.service') }
  end

  context 'when preflight rejects a managed configuration with candidate validation disabled' do
    recipe do
      haproxy_config_global 'global' do
        validate_config false
      end

      haproxy_service 'haproxy' do
        config_test_fail_action :log
        action :restart
      end
    end

    it 'skips the service restart' do
      path = '/etc/haproxy/haproxy.cfg'
      allow(::File).to receive(:exist?).and_call_original
      allow(::File).to receive(:exist?).with(path).and_return(true)
      check = instance_double(Mixlib::ShellOut, exitstatus: 1)
      allow(check).to receive(:run_command).and_return(check)
      allow(Mixlib::ShellOut).to receive(:new).and_call_original
      allow(Mixlib::ShellOut).to receive(:new).with('/usr/sbin/haproxy', '-Ws', '-c', '-q', '-f', path).and_return(check)

      expect(chef_run).not_to restart_systemd_unit('haproxy.service')
      expect(check).to have_received(:run_command)
    end
  end
end
