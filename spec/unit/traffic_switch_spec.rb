# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require_relative '../../libraries/traffic_switch'

describe Haproxy::Cookbook::TrafficSwitch do
  subject(:promotion) { described_class.new(path, '/run/admin.sock', %w(blue green), 'green') }

  let(:path) { File.join(@directory, 'payments.map') }
  let(:stats) { "# pxname,svname,status,weight,type,check_status,\ngreen,app,UP,1,2,L7OK,\n" }
  let(:update) { "set map #{path} active green" }

  around do |example|
    Dir.mktmpdir do |directory|
      @directory = directory
      example.run
    end
  end

  before do
    File.write(path, "active blue\n")
    File.chmod(0o640, path)
    @live = 'blue'
    allow(promotion).to receive(:command).with("show map #{path}") { "0xabc active #{@live}\n\n" }
    allow(promotion).to receive(:command).with('show stat').and_return(stats)
    allow(promotion).to receive(:command).with(update) do
      @live = 'green'
      "\n"
    end
  end

  it 'updates both copies once and preserves permissions' do
    expect(promotion.change_required?).to be(true)
    promotion.switch!
    expect(File.read(path)).to eq("active green\n")
    expect(File.stat(path).mode & 0o777).to eq(0o640)
    expect(@live).to eq('green')
    expect(promotion.change_required?).to be(false)
    promotion.switch!
    expect(promotion).to have_received(:command).with(update).once
  end

  it 'repairs disk drift without a runtime write' do
    @live = 'green'
    promotion.switch!
    expect(File.read(path)).to eq("active green\n")
    expect(promotion).not_to have_received(:command).with(update)
  end

  it 'repairs runtime drift without replacing the map file' do
    File.write(path, "active green\n")
    inode = File.stat(path).ino
    expect(promotion.change_required?).to be(true)
    promotion.switch!
    expect(@live).to eq('green')
    expect(File.stat(path).ino).to eq(inode)
  end

  it 'refuses missing, unknown and unsafe backend names' do
    [nil, 'other', "blue\nquit"].each do |target|
      expect { described_class.new(path, '/run/admin.sock', %w(blue green), target) }.to raise_error(ArgumentError)
    end
    expect { described_class.new(path, '/run/admin.sock', ['green;quit'], 'green;quit') }.to raise_error(ArgumentError)
  end

  it 'leaves routing intact for missing, down, unchecked, drained or zero-weight targets' do
    ['blue,app,UP,1,2,L7OK', 'green,app,DOWN,1,2,L7OK', 'green,app,UP,1,2,INI',
     'green,app,DRAIN,1,2,L4OK', 'green,app,UP,0,2,L4OK', 'green,BACKEND,UP,1,1,L4OK'].each do |row|
      allow(promotion).to receive(:command).with('show stat').and_return(stats.lines.first + row + ",\n")
      expect { promotion.switch! }.to raise_error(/health check/)
    end
    expect(File.read(path)).to eq("active blue\n")
    expect(promotion).not_to have_received(:command).with(update)
  end

  it 'rejects multi-entry maps and symlinks' do
    File.write(path, "active blue\nother green\n")
    expect { promotion.switch! }.to raise_error(/one active/)
    File.rename(path, "#{path}.old")
    File.symlink("#{path}.old", path)
    expect { promotion.switch! }.to raise_error(Errno::ELOOP)
  end

  it 'restores the persisted target when HAProxy rejects or ignores the write' do
    allow(promotion).to receive(:command).with(update).and_return("Permission denied\n", "\n")
    expect { promotion.switch! }.to raise_error(/admin socket/)
    expect(File.read(path)).to eq("active blue\n")
    expect { promotion.switch! }.to raise_error(/verification failed/)
    expect(File.read(path)).to eq("active blue\n")
  end

  it 'rolls back a write that timed out after taking effect' do
    allow(promotion).to receive(:command).with(update) do
      @live = 'green'
      raise Timeout::Error
    end
    expect(promotion).to receive(:command).with("set map #{path} active blue").and_return("\n")
    expect { promotion.switch! }.to raise_error(Timeout::Error)
    expect(File.read(path)).to eq("active blue\n")
  end
end
