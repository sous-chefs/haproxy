# frozen_string_literal: true

require 'spec_helper'
require 'tempfile'

describe 'HAProxy execution policy' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_config_global, :haproxy_frontend

  %w(lua-load lua-load-per-thread external-check insecure-fork-wanted insecure-setuid-wanted).each do |directive|
    context "unacknowledged #{directive}" do
      recipe do
        haproxy_config_global 'global' do
          extra_options directive => ''
        end
      end

      it { expect { chef_run }.to raise_error(ArgumentError, /allowed_execution_directives/) }
    end
  end

  context 'wildcard permissions' do
    recipe do
      haproxy_config_global 'global' do
        allowed_execution_directives ['*']
      end
    end

    it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed) }
  end

  context 'when only lua-load is acknowledged' do
    recipe do
      haproxy_frontend 'first' do
        validate_config false
      end
      haproxy_config_global 'global' do
        allowed_execution_directives ['lua-load']
        extra_options 'lua-load' => '/etc/haproxy/a.lua'
      end
    end

    it { is_expected.to render_file('/etc/haproxy/haproxy.cfg').with_content('lua-load /etc/haproxy/a.lua') }

    it 'uses the final global settings for templates declared earlier' do
      verification = chef_run.template('/etc/haproxy/haproxy.cfg').verify.first
      Tempfile.create('haproxy') do |file|
        file.write("global\n  lua-load /etc/haproxy/a.lua\n  # external-check\n")
        file.flush
        expect(verification.verify(file.path)).to be true
        file.write("  lua-load-per-thread /etc/haproxy/b.lua\n")
        file.flush
        expect { verification.verify(file.path) }.to raise_error(ArgumentError, /lua-load-per-thread/)
      end
    end

    it 'checks external checks from a backend in the final candidate' do
      verification = chef_run.template('/etc/haproxy/haproxy.cfg').verify.first
      Tempfile.create('haproxy') do |file|
        file.write("backend servers\n  option external-check\n")
        file.close
        expect { verification.verify(file.path) }.to raise_error(ArgumentError, /external-check/)
      end
    end
  end
end
