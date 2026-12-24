# frozen_string_literal: true

require 'socket'
require 'tempfile'
require 'timeout'

module Haproxy
  module Cookbook
    class TrafficSwitch
      def initialize(map_path, socket_path, backends, target)
        unless backends.include?(target) && backends.all? { |name| name.is_a?(String) && name.match?(/\A[\w-][\w.-]*\z/) }
          raise ArgumentError, 'Select a target from the allowed HAProxy backend names'
        end

        @map = map_path
        @socket = socket_path
        @backends = backends
        @target = target
      end

      def change_required?
        disk != @target || live != @target
      end

      def switch!
        previous = disk
        running = live
        return if previous == @target && running == @target

        raise 'Target backend needs an UP server with a successful health check' unless healthy?

        persist(@target) unless previous == @target
        begin
          select_backend(@target) unless running == @target
          raise 'HAProxy traffic switch verification failed' unless live == @target && disk == @target
        rescue StandardError
          persist(previous) unless previous == @target
          select_backend(running) unless live == running
          raise
        end
      end

      private

      def command(request)
        Timeout.timeout(5) do
          UNIXSocket.open(@socket) do |socket|
            socket.puts request
            socket.read
          end
        end
      end

      def disk
        File.open(@map, File::RDONLY | File::NOFOLLOW | File::NONBLOCK) do |file|
          raise 'Expected a regular HAProxy map' unless file.stat.file?

          parse(file.read, /\Aactive ([\w.-]+)\n?\z/)
        end
      end

      def live
        parse(command("show map #{@map}"), /\A0x[\da-fA-F]+ active ([\w.-]+)\n+\z/)
      end

      def parse(data, pattern)
        backend = data[pattern, 1]
        raise 'Expected one active entry pointing to an allowed backend' unless @backends.include?(backend)

        backend
      end

      def healthy?
        header, *rows = command('show stat').lines
        return false unless header&.start_with?('# pxname,')

        fields = header.delete_prefix('# ').strip.split(',')
        rows.any? do |row|
          values = fields.zip(row.split(',')).to_h
          values['pxname'] == @target && values['type'] == '2' && values['status'] == 'UP' &&
            values['weight'].to_i.positive? && %w(L4OK L6OK L7OK).include?(values['check_status'])
        end
      end

      def select_backend(backend)
        reply = command("set map #{@map} active #{backend}")
        raise 'HAProxy rejected the map update. Check admin socket access' unless reply.strip.empty?
      end

      def persist(backend)
        stat = File.lstat(@map)
        raise 'Expected a regular HAProxy map' unless stat.file?

        Tempfile.create('traffic', File.dirname(@map)) do |file|
          file.puts "active #{backend}"
          file.chown(stat.uid, stat.gid)
          file.chmod(stat.mode & 0o777)
          file.fsync
          File.rename(file.path, @map)
        end
      end
    end
  end
end
