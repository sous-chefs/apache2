# frozen_string_literal: true

provides :apache2_reverse_proxy_site
unified_mode true

use '_partial/_proxy_site'

property :backend, String, required: [:create],
                           regex: %r{\Ahttps?://[a-zA-Z0-9][a-zA-Z0-9.-]*(?::[0-9]{1,5})?(?:/[a-zA-Z0-9._~-]+)*/?\z}
property :backend_ca_file, String, regex: %r{\A/[a-zA-Z0-9_./+-]+\z}
property :proxy_timeout, Integer, callbacks: { 'must be positive' => :positive?.to_proc }
property :preserve_host, [true, false], default: false

action :create do
  port = new_resource.backend[/:(\d+)/, 1]
  raise ArgumentError, 'Backend port must be between 1 and 65535' if port && !(1..65_535).cover?(port.to_i)

  if new_resource.backend.start_with?('https://')
    raise ArgumentError, 'HTTPS backends require backend_ca_file' unless new_resource.backend_ca_file
  elsif new_resource.backend_ca_file
    raise ArgumentError, 'backend_ca_file requires an HTTPS backend'
  end

  configure_site('reverse_proxy')
end

action :delete do
  file site_file('reverse_proxy') do
    action :delete
  end
end
