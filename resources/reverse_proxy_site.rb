# frozen_string_literal: true

provides :apache2_reverse_proxy_site
unified_mode true

use '_partial/_proxy_site'

property :backend, String, required: [:create]
property :paths, Hash, default: {}
property :backend_ca_file, String, regex: %r{\A/[a-zA-Z0-9_./+-]+\z}
property :proxy_timeout, Integer, callbacks: { 'must be positive' => :positive?.to_proc }
property :preserve_host, [true, false], default: false

action :create do
  new_resource.paths.each_key do |path|
    unless path.is_a?(String) && path.match?(%r{\A(?:/(?!\.{1,2}/)[a-zA-Z0-9._~-]+)+/\z})
      raise ArgumentError, 'Proxy paths must be non-root prefixes ending in /'
    end
  end

  destinations = new_resource.paths.values + [new_resource.backend]
  destinations.each do |url|
    unless url.is_a?(String) && url.match?(%r{\A(?:(?:https?|wss?)://[a-zA-Z0-9][a-zA-Z0-9.-]*(?::[0-9]{1,5})?|balancer://[a-zA-Z0-9][a-zA-Z0-9_-]*)(?:/(?!\.{1,2}(?:/|\z))[a-zA-Z0-9._~-]+)*/?\z})
      raise ArgumentError, 'Invalid proxy backend URL'
    end

    port = url[/:(\d+)/, 1]
    raise ArgumentError, 'Backend port must be between 1 and 65535' if port && !(1..65_535).cover?(port.to_i)
  end

  if destinations.any? { |url| url.start_with?('https://', 'wss://') }
    raise ArgumentError, 'HTTPS and WSS backends require backend_ca_file' unless new_resource.backend_ca_file
  elsif new_resource.backend_ca_file
    raise ArgumentError, 'backend_ca_file requires an HTTPS or WSS backend'
  end

  configure_site('reverse_proxy')
end

action :delete do
  file site_file('reverse_proxy') do
    action :delete
  end
end
