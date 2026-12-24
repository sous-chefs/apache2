# frozen_string_literal: true

provides :apache2_tls_site
unified_mode true

action_class do
  include Apache2::Cookbook::Helpers
end

property :site_name, String, name_property: true, regex: /\A[a-zA-Z0-9][a-zA-Z0-9_.-]*\z/
property :server_name, String, required: [:create], regex: /\A[a-zA-Z0-9][a-zA-Z0-9.-]*\z/
property :port, Integer, default: 443, callbacks: { 'must be a valid port' => ->(value) { (1..65_535).cover?(value) } }
property :http2, [true, false], default: false
path_pattern = %r{\A(?:/(?!\.{1,2}(?:/|\z))[\w.+-]+)+\z}
property :document_root, String, required: [:create], regex: path_pattern
property :certificate_file, String, required: [:create], regex: path_pattern
property :key_file, String, required: [:create], regex: path_pattern

action :create do
  target = "#{apache_dir}/sites-enabled/tls-#{new_resource.site_name.delete_suffix('.conf')}.conf"
  raise ArgumentError, 'Refusing a symlinked TLS site' if ::File.symlink?(target)

  validator = platform_family?('debian', 'suse') ? apachectl : apache_binary
  main = ::File.join(apache_conf_dir, platform_family?('debian') ? 'apache2.conf' : 'httpd.conf')
  template target do
    cookbook 'apache2'
    source 'tls_site.conf.erb'
    owner 'root'
    group 'root'
    mode '0644'
    variables(site: new_resource)
    atomic_update true
    verify { |candidate| Apache2::Cookbook::SiteValidation.check(main, target, candidate, validator) }
  end
end

action :delete do
  file "#{apache_dir}/sites-enabled/tls-#{new_resource.site_name.delete_suffix('.conf')}.conf" do
    action :delete
  end
end
