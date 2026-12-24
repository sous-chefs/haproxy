# frozen_string_literal: true

require 'spec_helper'

describe 'haproxy_runtime_socket' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_runtime_socket, :haproxy_config_global

  context 'with two UNIX sockets and a repeated declaration' do
    recipe do
      haproxy_config_global 'global'
      haproxy_runtime_socket '/run/read.sock'
      haproxy_runtime_socket '/var/run/haproxy.sock'
      haproxy_runtime_socket '/var/run/haproxy.sock' do
        level 'admin'
        user 'root'
        group 'operators'
        mode '0660'
      end
    end

    it 'preserves sibling directives and renders one directive per socket' do
      is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content { |content|
        expect(content.lines.grep(/stats socket/).map(&:strip)).to eq([
                                                                        'stats socket /run/read.sock user haproxy group haproxy mode 0600 level user',
                                                                        'stats socket /var/run/haproxy.sock user root group operators mode 0660 level admin',
                                                                      ])
        expect(content).to include('stats timeout 2m')
      }
    end
  end

  context 'removing a socket' do
    recipe do
      haproxy_config_global 'global'
      haproxy_runtime_socket '/run/extra.sock'
      haproxy_runtime_socket '/run/extra.sock' do
        action :delete
      end
    end

    it { is_expected.not_to render_file('/etc/haproxy/haproxy.cfg').with_content('/run/extra.sock') }
    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('stats socket /var/run/haproxy.sock') }
  end

  context 'removing an absent socket' do
    recipe do
      haproxy_runtime_socket '/run/missing.sock' do
        action :delete
      end
    end

    it { is_expected.not_to create_template('/etc/haproxy/haproxy.cfg') }
  end

  context 'with an invalid path' do
    recipe do
      haproxy_config_global 'global'
      haproxy_runtime_socket "/run/a.sock\n  stats socket /run/b.sock"
    end

    it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed) }
  end
end
