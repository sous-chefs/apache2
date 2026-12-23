# frozen_string_literal: true

provides :apache2_php_fpm_site
unified_mode true

use '_partial/_proxy_site'

property :document_root, String, required: [:create], regex: %r{\A/[a-zA-Z0-9_./+-]+\z}
property :socket, String, required: [:create], regex: %r{\A/[a-zA-Z0-9_./+-]+\z}

action :create do
  raise ArgumentError, 'A dedicated document root is required' if ::File.expand_path(new_resource.document_root) == '/'

  configure_site('php_fpm')
end

action :delete do
  file site_file('php_fpm') do
    action :delete
  end
end
