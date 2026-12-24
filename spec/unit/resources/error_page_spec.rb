# frozen_string_literal: true

require 'spec_helper'

describe 'haproxy_error_page' do
  platform 'ubuntu', '24.04'
  step_into :haproxy_error_page

  context 'a UTF-8 error page' do
    recipe do
      haproxy_error_page 'maintenance' do
        status 503
        body 'Café'
      end
    end

    it 'writes a complete HTTP response with CRLF headers and byte-accurate length' do
      expected = [
        'HTTP/1.1 503 Service Unavailable',
        'Cache-Control: no-cache',
        'Connection: close',
        'Content-Type: text/html; charset=utf-8',
        'Content-Length: 5',
        '',
        'Café',
      ].join("\r\n")
      is_expected.to create_file('/etc/haproxy/maintenance.http').with(content: expected, mode: '0640')
    end
  end

  context 'a plain text response at a custom path' do
    recipe do
      haproxy_error_page 'limit' do
        path '/srv/429.http'
        status 429
        content_type 'text/plain'
        body 'Try again'
      end
    end

    it 'applies the selected status and content type' do
      is_expected.to render_file('/srv/429.http').with_content(%r{HTTP/1.1 429 Too Many Requests.*Content-Type: text/plain}m)
    end
  end

  context 'a malformed response header' do
    recipe do
      haproxy_error_page 'malformed' do
        status 502
        content_type "text/plain\r\nContent-Length: 12"
        body 'Gateway error'
      end
    end

    it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /content_type/) }
  end

  context 'an unsupported status' do
    recipe do
      haproxy_error_page 'invalid' do
        status 777
        body 'Invalid'
      end
    end

    it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /status/) }
  end

  context 'deletion' do
    recipe do
      haproxy_error_page('maintenance') { action :delete }
    end

    it { is_expected.to delete_file('/etc/haproxy/maintenance.http') }
  end
end
