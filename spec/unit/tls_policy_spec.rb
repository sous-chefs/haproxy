# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/tls_policy'

RSpec.describe Haproxy::Cookbook::TlsPolicy do
  let(:defaults) do
    "global\n  ssl-default-bind-options ssl-min-ver TLSv1.2\n  ssl-default-server-options ssl-min-ver TLSv1.2\n"
  end

  [
    'ssl-default-bind-options ssl-min-ver TLSv1.1',
    'ssl-default-server-options ssl-max-ver TLSv1.0',
    'bind :443 ssl force-tlsv11',
    'bind :443 ssl no-tlsv12',
    'default-bind ssl force-sslv3',
    'server api 127.0.0.1:443 ssl force-tlsv10',
    'server-template api 1-3 example.test:443 ssl ssl-min-ver SSLv3',
    'default-server ssl ssl-min-ver TLSv1.3 ssl-min-ver TLSv1.1',
    'peer other 127.0.0.1:8000 ssl ssl-min-ver "TLSv1.1"',
    'ssl-server-verify none',
    'server api 127.0.0.1:443 ssl verify none',
    'server-template api 1-3 example.test:443 ssl verify NONE',
    'default-server ssl verify none',
  ].each do |directive|
    it "rejects #{directive}" do
      expect { described_class.validate!(defaults + directive) }.to raise_error(ArgumentError, /TLS/)
    end
  end

  it 'allows normal HTTP, client certificate settings, and stricter TLS versions' do
    expect(described_class.validate!(defaults + <<~CFG)).to be true
      frontend secure
        bind :443 ssl crt /etc/ssl/example.pem verify none ssl-min-ver TLSv1.3
      backend origin
        server web 127.0.0.1:8043 ssl verify required ca-file /etc/ssl/ca.pem
        http-response set-header Example "verify none"
    CFG
  end

  it 'keeps support for plain connections without global TLS configuration' do
    expect(described_class.validate!("bind :80\nserver web 127.0.0.1:8080")).to be true
  end

  it 'accepts an explicit local minimum without globals' do
    expect(described_class.validate!('bind :443 ssl ssl-min-ver TLSv1.2')).to be true
  end

  ['bind :443 ssl', 'server web 127.0.0.1:443 ssl', 'default-server check-ssl', 'tcp-check connect ssl'].each do |directive|
    it "requires an explicit or inherited floor for #{directive}" do
      expect { described_class.validate!(directive) }.to raise_error(ArgumentError, /TLS/)
    end
  end

  it 'does not mistake server names or health check payloads for TLS options' do
    expect(described_class.validate!(<<~CFG)).to be true
      server verify 127.0.0.1:9000 check
      server ssl 127.0.0.1:9001
      tcp-check send verify none
      http-check send meth GET uri / hdr X-Example force-tlsv11
    CFG
  end
end
