# frozen_string_literal: true

provides :apache2_php_fpm_site
unified_mode true

use '_partial/_proxy_site'

property :document_root, String, required: [:create], regex: %r{\A/[a-zA-Z0-9_./+-]+\z}
property :socket, String, regex: %r{\A/[a-zA-Z0-9_./+-]+\z}

property :tcp_host, String, regex: /\A[a-zA-Z0-9][a-zA-Z0-9.-]*\z/
property :tcp_port, Integer, callbacks: { 'must be a valid port' => proc { |value| (1..65_535).cover?(value) } }

action :create do
  if new_resource.socket.nil? == new_resource.tcp_host.nil? || (new_resource.socket && new_resource.tcp_port)
    raise ArgumentError, 'Set either socket or tcp_host, with tcp_port only for TCP'
  end

  raise ArgumentError, 'A dedicated document root is required' if ::File.expand_path(new_resource.document_root) == '/'

  configure_site('php_fpm')
end

action :delete do
  file site_file('php_fpm') do
    action :delete
  end
end
