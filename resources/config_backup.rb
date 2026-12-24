# frozen_string_literal: true

provides :haproxy_config_backup
unified_mode true

property :backup_path, String, name_property: true, regex: %r{\A/}
property :config_file, String, default: '/etc/haproxy/haproxy.cfg', regex: %r{\A/}
property :config_validation_binary, String, default: '/usr/sbin/haproxy', regex: %r{\A/}
property :config_owner, String, default: 'root'
property :config_group, String, default: 'haproxy'
property :config_file_mode, String, default: '0640', regex: /\A0[0-7]{3}\z/

property :allowed_execution_directives, Array, default: [], callbacks: {
  'must list individual Lua or external execution directives' => lambda do |names|
    (names - Haproxy::Cookbook::ExecutionPolicy::DIRECTIVES).empty?
  end,
}

action_class do
  def check_paths!
    config = new_resource.config_file
    snapshot = new_resource.backup_path
    if ::File.expand_path(config) == ::File.expand_path(snapshot) || ::File.identical?(config, snapshot)
      raise ArgumentError, 'Configuration and backup must use different files'
    end

    [config, snapshot].each do |path|
      if ::File.symlink?(path) || (::File.exist?(path) && !::File.file?(path))
        raise ArgumentError, 'Expected a regular file for HAProxy configuration and backup'
      end
    end
  end

  def copy_validated(source, destination, restoring: false)
    check_paths!
    binary = new_resource.config_validation_binary
    allowed = new_resource.allowed_execution_directives
    file destination do
      owner restoring ? new_resource.config_owner : 'root'
      group restoring ? new_resource.config_group : 'root'
      mode restoring ? new_resource.config_file_mode : '0600'
      backup false
      sensitive true
      atomic_update true
      content lazy { Haproxy::Cookbook::ConfigSnapshot.read(source, restoring: restoring, allowed: allowed) }
      verify do |candidate|
        Mixlib::ShellOut.new(binary, '-c', '-q', '-f', candidate).run_command.exitstatus == 0
      end
    end
  end
end

action :create do
  copy_validated(new_resource.config_file, new_resource.backup_path)
end

action :restore do
  copy_validated(new_resource.backup_path, new_resource.config_file, restoring: true)
end

action :delete do
  check_paths!
  file new_resource.backup_path do
    backup false
    sensitive true
    action :delete
  end
end
