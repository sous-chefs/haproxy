# frozen_string_literal: true

require 'socket'
require 'timeout'

module Haproxy
  module Cookbook
    module ServerState
      def self.capture(path)
        data = Timeout.timeout(5) do
          begin
            UNIXSocket.open(path) do |socket|
              socket.puts 'show servers state'
              socket.read
            end
          rescue Errno::ENOENT, Errno::ECONNREFUSED
            # systemd can report a just-started process before the socket opens.
            sleep 0.1
            retry
          end
        end

        version, header, *servers = data.lines
        unless version == "1\n" && header&.start_with?('# be_id be_name srv_id srv_name ') && data.end_with?("\n")
          raise 'Invalid HAProxy server state response'
        end

        columns = header.split.size - 1
        unless servers.all? { |line| line.strip.empty? || line.split.size == columns }
          raise 'Incomplete HAProxy server state response'
        end

        data
      end
    end
  end
end
