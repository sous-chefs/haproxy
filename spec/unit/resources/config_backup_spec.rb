# frozen_string_literal: true

require 'spec_helper'

describe 'haproxy_config_backup' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_config_backup

  context 'creating a snapshot' do
    recipe do
      haproxy_config_backup '/var/backups/haproxy.cfg'
    end

    it 'keeps the backup private and atomic' do
      is_expected.to create_file('/var/backups/haproxy.cfg').with(
        owner: 'root', group: 'root', mode: '0600', sensitive: true, atomic_update: true, backup: false
      )
    end
  end

  context 'restoring a non-default configuration' do
    recipe do
      haproxy_config_backup '/var/backups/proxy.cfg' do
        config_file '/etc/proxy/proxy.cfg'
        config_group 'proxy'
        config_validation_binary '/opt/proxy/sbin/haproxy'
        action :restore
      end
    end

    it 'restores the requested path with its configured permissions' do
      is_expected.to create_file('/etc/proxy/proxy.cfg').with(
        owner: 'root', group: 'proxy', mode: '0640', sensitive: true, atomic_update: true
      )
    end
  end

  context 'deleting a snapshot' do
    recipe do
      haproxy_config_backup '/var/backups/proxy.cfg' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/var/backups/proxy.cfg') }
    it { is_expected.not_to delete_file('/etc/haproxy/haproxy.cfg') }
  end

  context 'when the backup path is the active configuration' do
    recipe do
      haproxy_config_backup '/etc/haproxy/../haproxy/haproxy.cfg' do
        action :delete
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /different/) }
  end
end
