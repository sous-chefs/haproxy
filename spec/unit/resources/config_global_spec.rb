# frozen_string_literal: true

require 'spec_helper'

describe 'haproxy_config_global' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_config_global, :haproxy_userlist

  context 'with the default TLS policy' do
    recipe do
      haproxy_config_global 'global'
      haproxy_userlist 'operators' do
        user 'alice' => 'insecure-password example'
      end
    end

    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('ssl-default-bind-options ssl-min-ver TLSv1.2') }
    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('ssl-default-server-options ssl-min-ver TLSv1.2') }
    it { is_expected.to create_template('/etc/haproxy/haproxy.cfg').with(sensitive: true) }
  end

  context 'when the TLS minimum is disabled' do
    recipe do
      haproxy_config_global 'global' do
        tls_minimum_1_2 false
      end
    end

    it { is_expected.not_to render_file('/etc/haproxy/haproxy.cfg').with_content('ssl-min-ver TLSv1.2') }
  end

  context 'with explicit TLS options' do
    recipe do
      haproxy_config_global 'global' do
        extra_options 'ssl-default-bind-options': 'ssl-min-ver TLSv1.3 no-tls-tickets'
      end
    end

    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('ssl-default-bind-options ssl-min-ver TLSv1.3 no-tls-tickets') }
    it { is_expected.not_to render_file('/etc/haproxy/haproxy.cfg').with_content('ssl-default-bind-options ssl-min-ver TLSv1.2') }
    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('ssl-default-server-options ssl-min-ver TLSv1.2') }
  end

  context 'adding flags to the TLS defaults' do
    recipe do
      haproxy_config_global 'global' do
        extra_options 'ssl-default-bind-options': 'no-tls-tickets',
                      'ssl-default-server-options': ['ssl-min-ver TLSv1.3', 'no-tls-tickets']
      end
    end

    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('ssl-default-bind-options ssl-min-ver TLSv1.2 no-tls-tickets') }
    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('ssl-default-server-options ssl-min-ver TLSv1.3 no-tls-tickets') }
  end
end
