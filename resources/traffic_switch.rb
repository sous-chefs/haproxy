# frozen_string_literal: true

provides :haproxy_traffic_switch
unified_mode true

property :map_path, String, required: true, regex: %r{\A/(?:[\w-][\w.-]*/)*[\w-][\w.-]*\z}
property :socket_path, String, required: true, regex: %r{\A/(?:[\w-][\w.-]*/)*[\w-][\w.-]*\z}
property :backends, Array, required: true
property :target, String, required: true

action :switch do
  target = new_resource.target
  switch = Haproxy::Cookbook::TrafficSwitch.new(new_resource.map_path, new_resource.socket_path, new_resource.backends, target)
  if switch.change_required?
    converge_by("Switch HAProxy map #{new_resource.map_path} to #{target}") do
      switch.switch!
    end
  end
end
