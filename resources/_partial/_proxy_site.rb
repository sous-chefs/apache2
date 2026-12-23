# frozen_string_literal: true

property :site_name, String, name_property: true, regex: /\A[a-zA-Z0-9][a-zA-Z0-9_.-]*\z/
property :server_name, String, required: [:create], regex: /\A[a-zA-Z0-9][a-zA-Z0-9.-]*\z/
property :port, Integer, default: 80, callbacks: { 'must be a valid port' => proc { |value| (1..65_535).cover?(value) } }

action_class do
  include Apache2::Cookbook::Helpers

  def site_file(kind)
    "#{apache_dir}/sites-enabled/#{kind}-#{new_resource.site_name.delete_suffix('.conf')}.conf"
  end

  def configure_site(kind)
    template site_file(kind) do
      cookbook 'apache2'
      source "#{kind}_site.conf.erb"
      mode '0644'
      variables(site: new_resource)
    end

    validator = platform_family?('debian') ? apachectl : apache_binary
    shell_out!(validator, '-t') unless Chef::Config[:why_run]
  end
end
