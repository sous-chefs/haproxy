# frozen_string_literal: true

include_controls 'haproxy-common'

describe file('/etc/haproxy/haproxy.cfg') do
  its('content') { should match(/^\s+ssl-default-bind-options ssl-min-ver TLSv1\.2$/) }
  its('content') { should match(/^\s+ssl-default-server-options ssl-min-ver TLSv1\.2$/) }
end
