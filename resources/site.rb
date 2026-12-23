# frozen_string_literal: true

provides :apache2_site
unified_mode true

property :site_name, String,
         name_property: true,
         description: 'Name of the site to enable/disable'

property :strict, [true, false], default: false

action :enable do
  site_key = site_basename
  if new_resource.strict && !apache_site_available?(site_key)
    raise ArgumentError, "Apache site #{site_key}.conf is missing from #{apache_dir}/sites-available"
  end

  execute "a2ensite #{site_key}" do
    command "/usr/sbin/a2ensite #{site_key}"
    not_if { apache_site_enabled?(site_key) }
    only_if { apache_site_available?(site_key) }
  end
end

action :disable do
  site_key = site_basename
  execute "a2dissite #{site_key}" do
    command "/usr/sbin/a2dissite #{site_key}"
    only_if { apache_site_enabled?(site_key) }
  end
end

action :delete do
  site_key = site_basename
  link ::File.join(apache_dir, 'sites-enabled', "#{site_key}.conf") do
    action :delete
  end
end

action_class do
  include Apache2::Cookbook::Helpers

  def site_basename
    new_resource.site_name.delete_suffix('.conf')
  end
end
