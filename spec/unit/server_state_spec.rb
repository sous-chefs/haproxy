# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/server_state'

describe Haproxy::Cookbook::ServerState do
  let(:socket) { instance_double(UNIXSocket) }
  let(:header) { "1\n# be_id be_name srv_id srv_name srv_addr\n" }

  before do
    allow(UNIXSocket).to receive(:open).with('/run/ops.sock').and_yield(socket)
    allow(socket).to receive(:puts).with('show servers state')
  end

  it 'returns the unmodified snapshot' do
    data = header + "3 backend 1 app 127.0.0.1\n\n"
    allow(socket).to receive(:read).and_return(data)
    expect(described_class.capture('/run/ops.sock')).to eq(data)
    expect(socket).to have_received(:puts).with('show servers state')
  end

  it 'rejects errors and truncated responses' do
    ['', "Permission denied\n", header + '3 backend 1 app 127.0.0.1', header + "3 backend\n"].each do |data|
      allow(socket).to receive(:read).and_return(data)
      expect { described_class.capture('/run/ops.sock') }.to raise_error(RuntimeError, /HAProxy server state response/)
    end
  end
end
