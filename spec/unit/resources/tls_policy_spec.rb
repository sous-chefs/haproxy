# frozen_string_literal: true

require 'spec_helper'
require 'tempfile'

describe 'HAProxy configuration TLS checks' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_config_global

  recipe do
    haproxy_config_global 'global' do
      validate_config false
    end
  end

  it 'checks the final rendered candidate even with the binary check disabled' do
    template = chef_run.template('/etc/haproxy/haproxy.cfg')
    Tempfile.create('haproxy') do |candidate|
      candidate.write("listen service\n  bind :443 ssl ssl-min-ver TLSv1.1\n")
      candidate.close
      expect { template.verify.first.verify(candidate.path) }.to raise_error(ArgumentError, /TLS/)
    end
  end
end
