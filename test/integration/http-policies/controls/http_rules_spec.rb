# frozen_string_literal: true

describe command('haproxy -c -f /etc/haproxy/haproxy.cfg') do
  its('exit_status') { should eq 0 }
end

# Use a fresh loopback source so repeated verification doesn't reuse counters.
source = "127.0.#{rand(1..254)}.#{rand(1..254)}"
describe command("curl -sS --interface #{source} -o /dev/null -w '%{http_code} ' 'http://127.0.0.1:8101/[1-3]'") do
  its('stdout') { should eq '200 200 429 ' }
end

describe command('curl -sSi http://127.0.0.1:8102/') do
  its('stdout') { should match(%r{HTTP/1.1 503}) }
  its('stdout') { should match(/^retry-after: 120/i) }
end

describe command('curl -sSi http://127.0.0.1:8102/old') do
  its('stdout') { should match(%r{HTTP/1.1 302}) }
  its('stdout') { should match(%r{^location: /new}i) }
end

describe command('curl -sSi http://127.0.0.1:8102/health') do
  its('stdout') { should match(%r{HTTP/1.1 301}) }
  its('stdout') { should match(%r{^location: https://127.0.0.1:8102/health}i) }
end

describe command("curl -sSi -X OPTIONS -H 'Origin: https://app.example.com' -H 'Access-Control-Request-Method: PUT' http://127.0.0.1:8103/") do
  its('stdout') { should match(%r{HTTP/1.1 204}) }
  its('stdout') { should match(%r{^access-control-allow-origin: https://app\.example\.com}i) }
  its('stdout') { should match(/^access-control-allow-credentials: true/i) }
  its('stdout') { should match(/^access-control-allow-methods: GET,PUT/i) }
  its('stdout') { should match(/^access-control-allow-headers: Content-Type,X-Request-ID/i) }
  its('stdout') { should match(/^access-control-max-age: 600/i) }
end

describe command("curl -sSi -H 'Origin: https://site.example.com' http://127.0.0.1:8103/") do
  its('stdout') { should match(%r{HTTP/1.1 200}) }
  its('stdout') { should match(%r{^access-control-allow-origin: https://site\.example\.com}i) }
end

describe command("curl -sSi -H 'Origin: https://unlisted.example.com' http://127.0.0.1:8103/") do
  its('stdout') { should match(/^vary: Origin/i) }
  its('stdout') { should_not match(/^access-control-allow-/i) }
end
