# frozen_string_literal: true

property :file_name, String, name_property: true, regex: /\A[a-zA-Z0-9_-][a-zA-Z0-9_.-]*\z/
property :path, String, regex: %r{\A/[^\r\n\x00]+\z}
property :owner, String, default: 'root'
property :group, String, default: 'haproxy'
property :mode, String, default: '0640', regex: /\A0[0-7]{3}\z/
