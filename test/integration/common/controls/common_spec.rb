# frozen_string_literal: true

describe directory '/etc/haproxy' do
  it { should exist }
  it { should be_owned_by 'root' }
end

describe file('/etc/haproxy/haproxy.cfg') do
  it { should exist }
  it { should be_owned_by 'root' }
  it { should be_grouped_into 'haproxy' }
end

describe service('haproxy') do
  it { should be_running }
end
