# frozen_string_literal: true

property :site_name, String, name_property: true, regex: /\A[a-zA-Z0-9][a-zA-Z0-9_.-]*\z/
property :server_name, String, required: [:create], regex: /\A[a-zA-Z0-9][a-zA-Z0-9.-]*\z/
property :port, Integer, default: 80, callbacks: { 'must be a valid port' => proc { |value| (1..65_535).cover?(value) } }

property :validate_before_replace, [true, false], default: false

action_class do
  include Apache2::Cookbook::Helpers

  def site_file(kind)
    "#{apache_dir}/sites-enabled/#{kind}-#{new_resource.site_name.delete_suffix('.conf')}.conf"
  end

  def configure_site(kind)
    target = site_file(kind)
    validator = platform_family?('debian') ? apachectl : apache_binary
    main = ::File.join(apache_conf_dir, platform_family?('debian') ? 'apache2.conf' : 'httpd.conf')
    staged = new_resource.validate_before_replace
    raise ArgumentError, 'Refusing a symlinked site' if staged && ::File.symlink?(target)

    template target do
      cookbook 'apache2'
      source "#{kind}_site.conf.erb"
      mode '0644'
      variables(site: new_resource)
      if staged
        atomic_update true
        verify { |candidate| Apache2::Cookbook::SiteValidation.check(main, target, candidate, validator) }
      end
    end

    shell_out!(validator, '-t') unless staged || Chef::Config[:why_run]
  end
end
