# frozen_string_literal: true

provides :apache2_reverse_proxy_site
unified_mode true

use '_partial/_proxy_site'

property :backend, String, required: [:create],
                           regex: %r{\Ahttp://[a-zA-Z0-9][a-zA-Z0-9.-]*(?::[0-9]{1,5})?(?:/[a-zA-Z0-9._~-]+)*/?\z}
property :preserve_host, [true, false], default: false

action :create do
  port = new_resource.backend[/:(\d+)/, 1]
  raise ArgumentError, 'Backend port must be between 1 and 65535' if port && !(1..65_535).cover?(port.to_i)

  configure_site('reverse_proxy')
end

action :delete do
  file site_file('reverse_proxy') do
    action :delete
  end
end
