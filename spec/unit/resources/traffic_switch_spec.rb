# frozen_string_literal: true

require 'spec_helper'
require_relative '../../../libraries/traffic_switch'

describe 'haproxy_traffic_switch' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_traffic_switch

  recipe do
    node.default['payments']['target'] = 'green'
    haproxy_traffic_switch 'payments' do
      socket_path '/run/admin.sock'
      map_path '/etc/haproxy/payments.map'
      backends %w(blue green)
      target lazy { node['payments']['target'] }
    end
  end

  it 'resolves the requested backend at converge time' do
    switch = double(change_required?: true)
    expect(Haproxy::Cookbook::TrafficSwitch).to receive(:new).with('/etc/haproxy/payments.map', '/run/admin.sock', %w(blue green), 'green').and_return(switch)
    expect(switch).to receive(:switch!)
    chef_run
  end
end
