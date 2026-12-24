# frozen_string_literal: true

include_controls 'haproxy-common'

describe http('http://127.0.0.1:8405/metrics') do
  its('status') { should eq 200 }
  its('body') { should match(/haproxy_process_/) }
end

describe http('http://127.0.0.1:8405/private') do
  its('status') { should eq 403 }
end

describe http('https://127.0.0.1:8443/', ssl_verify: false) do
  its('status') { should eq 200 }
  its('body') { should eq 'healthy' }
end
