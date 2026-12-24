# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require_relative '../../libraries/config_snapshot'
require_relative '../../libraries/execution_policy'
require_relative '../../libraries/tls_policy'

describe Haproxy::Cookbook::ConfigSnapshot do
  around do |example|
    Dir.mktmpdir do |dir|
      @source = File.join(dir, 'snapshot.cfg')
      example.run
    end
  end

  def restore(allowed = [])
    described_class.read(@source, restoring: true, allowed: allowed)
  end

  it 'restores a trusted snapshot unchanged' do
    contents = "listen demo\n  bind 127.0.0.1:18083\n"
    File.write(@source, contents)
    expect(restore).to eq(contents)
  end

  it 'retains historical settings when taking a snapshot but refuses to restore them' do
    contents = "global\n  ssl-default-bind-options ssl-min-ver TLSv1.1\n  insecure-fork-wanted\n"
    File.write(@source, contents)
    expect(described_class.read(@source, restoring: false, allowed: [])).to eq(contents)
    expect { restore(['insecure-fork-wanted']) }.to raise_error(ArgumentError, /TLS 1.2/)
  end

  it 'rejects a backend without certificate verification' do
    File.write(@source, "backend demo\n  server app 127.0.0.1:443 ssl ssl-min-ver TLSv1.2 verify none\n")
    expect { restore }.to raise_error(ArgumentError, /verification/)
  end

  it 'requires separate acknowledgement for each execution directive' do
    contents = "global\n  lua-load /etc/haproxy/check.lua\n  insecure-fork-wanted\n"
    File.write(@source, contents)
    expect { restore }.to raise_error(ArgumentError, /lua-load in haproxy_config_backup/)
    expect { restore(['lua-load']) }.to raise_error(ArgumentError, /insecure-fork-wanted/)
    expect(restore(%w(lua-load insecure-fork-wanted))).to eq(contents)
  end

  it 'refuses a symbolic link at read time' do
    File.write("#{@source}.target", 'global')
    File.symlink("#{@source}.target", @source)
    expect { restore }.to raise_error(ArgumentError, /symlink/)
  end
end
