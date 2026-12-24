# frozen_string_literal: true

provides :apache2_install
unified_mode true
include Apache2::Cookbook::Helpers

use '_partial/_common'

property :apache_pkg, String,
         default: lazy { default_apache_pkg },
         description: 'Name of the apache package to install.
Defaults to platform specific names, see libraries/helpers.rb'

property :apache_version, String,
         default: '',
         description: 'Version of the apache package to install.
Defaults to the newest available.'

property :apache_user, String,
         default: lazy { default_apache_user },
         description: 'Set to override the default apache2 user.' \
'Defaults to platform specific locations, see libraries/helpers.rb'

property :apache_group, String,
         default: lazy { default_apache_group },
         description: 'Set to override the default apache2 user.' \
'Defaults to platform specific locations, see libraries/helpers.rb'

property :log_dir, String,
         default: lazy { default_log_dir },
         description: 'Log directory location.' \
'Defaults to platform specific locations, see libraries/helpers.rb'

property :error_log, String,
         default: lazy { default_error_log },
         description: 'Error log location.' \
'Defaults to platform specific locations, see libraries/helpers.rb'

property :log_level, String,
         default: 'warn',
         description: 'Log level for apache2'

property :apache_locale, String,
         default: 'system',
         description: 'Locale for apache2, defaults to the system locale'

property :status_url, String,
         default: 'http://localhost:80/server-status',
         description: 'URL for status checks'

property :server_name, String,
         default: 'localhost',
         description: 'Sets the ServerName directive'

property :server_signature, String,
         equal_to: %w(On Off EMail),
         default: 'Off',
         description: 'Sets the ServerSignature directive'

property :server_tokens, String,
         equal_to: %w(Major Minor Min Minimal Prod ProductOnly OS Full),
         default: 'Prod',
         description: 'Sets the ServerTokens directive'

property :trace_enable, String,
         equal_to: %w(On Off extended),
         default: 'Off',
         description: 'Sets the TraceEnable directive'

property :default_charset, [String, Array],
         coerce: proc { |p| p.is_a?(Array) ? p : Array(p) },
         description: 'Sets the AddDefaultCharset directive for each element provided'

property :httpd_t_timeout, Integer,
         default: 10,
         description: 'Service timeout setting. Defaults to 10 seconds'

property :mpm, String,
         default: lazy { default_mpm },
         description: 'Multi-processing Module.' \
'Defaults to platform specific locations, see libraries/helpers.rb'

property :mpm_conf, Hash,
         default: {},
         description: 'Multi-processing Module configuration options.'

property :modules, [String, Array],
         default: lazy { default_modules },
         description: 'List of default modules activated.'

property :acknowledged_modules, Array, default: [],
                                       description: 'Guarded modules explicitly accepted in the modules list.'

property :mod_conf, Hash,
         default: {},
         description: 'other default modules optional configuration, passed with an Hash of Hash using the module name as key.'

property :listen, [String, Array],
         default: %w(80 443),
         coerce: proc { |p| p.is_a?(Array) ? p : Array(p) },
         description: 'Port to listen on. Defaults to both 80 & 443'

property :keep_alive, String,
         equal_to: %w(On Off),
         default: 'On',
         description: 'Persistent connection feature of HTTP/1.1 provide long-lived HTTP sessions'

property :max_keep_alive_requests, Integer,
         default: 1000,
         description: 'MaxKeepAliveRequests'

property :keep_alive_timeout, Integer,
         default: 2,
         description: 'KeepAliveTimeout'

property :docroot_dir, String,
         default: lazy { default_docroot_dir },
         description: 'Apache document root.' \
'Defaults to platform specific locations, see libraries/helpers.rb'

property :run_dir, String,
         default: lazy { default_run_dir },
         description: 'Location for APACHE_RUN_DIR.' \
'Defaults to platform specific locations, see libraries/helpers.rb'

property :access_file_name, String,
         default: '.htaccess',
         description: 'Access filename'

property :timeout, [Integer, String],
         coerce: proc { |m| m.is_a?(Integer) ? m.to_s : m },
         default: 60,
         description: 'The number of seconds before receives and sends time out'

property :envvars_additional_params, Hash,
         description: 'Hash of additional environment variables to add to the envvars file'

property :sysconfig_additional_params, Hash,
         description: 'Hash of additional sysconfig parameters to apply to the system'

action :install do
  Apache2::Cookbook::ModulePolicy.validate_modules(new_resource.modules, new_resource.acknowledged_modules)
  package [new_resource.apache_pkg, perl_pkg] do
    version [new_resource.apache_version, nil] unless new_resource.apache_version.empty?
  end
  # Disabling for now as we don't have Fedora support (right now)
  # package 'perl-Getopt-Long-Descriptive' if platform?('fedora')

  # Setup the config directories as per Debian for easier adding and removing config
  # If we didn't do this, we would need to use the line cookbook to remove and add config from
  # a single file.
  directory apache_dir do
    mode '0750'
    owner 'root'
    group new_resource.root_group
  end

  %w(sites-available sites-enabled mods-available mods-enabled conf-available conf-enabled).each do |dir|
    directory "#{apache_dir}/#{dir}" do
      mode '0750'
      owner 'root'
      group new_resource.root_group
    end
  end

  directory new_resource.log_dir do
    # On EL match the httpd package's tmpfiles.d mode (0700 root:root) so
    # systemd-tmpfiles doesn't revert it between converges. See cache_dir below.
    mode platform_family?('rhel', 'fedora', 'amazon') ? '0700' : '0750'
    recursive true
  end

  template '/usr/sbin/a2enmod' do
    source 'a2enmod.erb'
    cookbook 'apache2'
    mode '0700'
    owner 'root'
    variables(
      apachectl: apachectl,
      apache_dir: apache_dir,
      lib_dir: lib_dir
    )
    group new_resource.root_group
    action :create
  end

  %w(a2ensite a2dissite a2dismod a2enconf a2disconf).each do |modscript|
    link "/usr/sbin/#{modscript}" do
      to '/usr/sbin/a2enmod'
    end
  end

  unless platform_family?('debian')
    template '/usr/local/bin/apache2_module_conf_generate.pl' do
      source 'apache2_module_conf_generate.pl.erb'
      cookbook 'apache2'
      mode '0750'
      owner 'root'
      group new_resource.root_group
    end

    with_run_context :root do
      execute 'generate-module-list' do
        command "/usr/local/bin/apache2_module_conf_generate.pl #{lib_dir} #{apache_dir}/mods-available"
        action :nothing
      end
    end
  end

  if platform_family?('suse')
    directory "#{apache_dir}/vhosts.d" do
      action :delete
      recursive true
    end

    %w(charset.conv default-vhost.conf default-server.conf default-vhost-ssl.conf errors.conf listen.conf mime.types mod_autoindex-defaults.conf mod_info.conf mod_log_config.conf mod_status.conf mod_userdir.conf mod_usertrack.conf uid.conf).each do |file|
      file "#{apache_dir}/#{file}" do
        action :delete
        backup false
      end
    end
  end

  directory "#{apache_dir}/ssl" do
    mode '0750'
    owner 'root'
    group new_resource.root_group
  end

  directory cache_dir do
    # EL's httpd package ships /usr/lib/tmpfiles.d/httpd.conf, which
    # systemd-tmpfiles re-applies at boot and during every httpd package
    # transaction. Match its 0700 apache:apache mode here so the two don't fight
    # and a second converge stays idempotent (this is also the layout that lets
    # the apache worker own its cache tree).
    if platform_family?('rhel', 'fedora', 'amazon')
      mode '0700'
      owner new_resource.apache_user
      group new_resource.apache_group
    else
      mode '0755'
      owner 'root'
      group new_resource.root_group
    end
  end

  directory lock_dir do
    case node['platform_family']
    when 'debian'
      mode '0750'
      owner new_resource.apache_user
      group new_resource.root_group
    when 'rhel', 'fedora', 'amazon'
      mode '0710'
      owner 'root'
      group new_resource.apache_group
    else
      mode '0750'
      owner 'root'
      group new_resource.root_group
    end
  end

  template "/etc/sysconfig/#{apache_platform_service_name}" do
    source 'etc-sysconfig-httpd.erb'
    cookbook 'apache2'
    owner 'root'
    group new_resource.root_group
    mode '0644'
    variables(
      apache_binary: apache_binary,
      apache_locale: new_resource.apache_locale,
      apache_pid_file: new_resource.apache_pid_file,
      sysconfig_additional_params: new_resource.sysconfig_additional_params
    )
    only_if { platform_family?('rhel', 'amazon', 'fedora', 'suse') }
  end

  template "#{apache_dir}/envvars" do
    source 'envvars.erb'
    cookbook 'apache2'
    owner 'root'
    group new_resource.root_group
    mode '0644'
    variables(
      lock_dir: lock_dir,
      log_dir: new_resource.log_dir,
      apache_user: new_resource.apache_user,
      apache_group: new_resource.apache_group,
      pid_file: apache_pid_file,
      apache_locale: new_resource.apache_locale,
      status_url: new_resource.status_url,
      run_dir: new_resource.run_dir,
      envvars_additional_params: new_resource.envvars_additional_params
    )
    only_if { platform_family?('debian') }
  end

  apache2_config 'apache2.conf' do
    access_file_name new_resource.access_file_name
    log_dir new_resource.log_dir
    error_log new_resource.error_log
    log_level new_resource.log_level
    apache_user new_resource.apache_user
    apache_group new_resource.apache_group
    keep_alive new_resource.keep_alive
    max_keep_alive_requests new_resource.max_keep_alive_requests
    keep_alive_timeout new_resource.keep_alive_timeout
    docroot_dir new_resource.docroot_dir
    timeout new_resource.timeout
    server_name new_resource.server_name
    template_cookbook new_resource.template_cookbook
  end

  apache2_conf 'security' do
    options(
      server_signature: new_resource.server_signature,
      server_tokens: new_resource.server_tokens,
      trace_enable: new_resource.trace_enable
    )
  end

  apache2_conf 'charset' do
    options(
      default_charset: new_resource.default_charset
    )
  end

  template 'ports.conf' do
    path     "#{apache_dir}/ports.conf"
    cookbook 'apache2'
    mode     '0644'
    variables(listen: new_resource.listen)
  end

  # MPM Support Setup
  case new_resource.mpm
  when 'event'
    if platform_family?('suse')
      suse_mpm_package 'apache2-event', remove: %w(apache2-prefork apache2-worker)
    else
      %w(mpm_prefork mpm_worker).each do |mpm|
        apache2_module mpm do
          action :disable
        end
      end

      apache2_module 'mpm_event' do
        mod_conf new_resource.mpm_conf || new_resource.mod_conf[:mpm_event]
      end
    end

  when 'prefork'
    if platform_family?('suse')
      suse_mpm_package 'apache2-prefork', remove: %w(apache2-event apache2-worker)
    else
      %w(mpm_event mpm_worker).each do |mpm|
        apache2_module mpm do
          action :disable
        end
      end

      apache2_module 'mpm_prefork' do
        mod_conf new_resource.mpm_conf || new_resource.mod_conf[:mpm_prefork]
      end
    end

  when 'worker'
    if platform_family?('suse')
      suse_mpm_package 'apache2-worker', remove: %w(apache2-event apache2-prefork)
    else
      %w(mpm_prefork mpm_event).each do |mpm|
        apache2_module mpm do
          action :disable
        end
      end

      apache2_module 'mpm_worker' do
        mod_conf new_resource.mpm_conf || new_resource.mod_conf[:mpm_worker]
      end
    end
  end

  Array(new_resource.modules).each do |mod|
    accepted = new_resource.acknowledged_modules.include?(Apache2::Cookbook::ModulePolicy.guarded_name(mod))
    apache2_module mod do
      acknowledge_risk accepted
      mod_conf new_resource.mod_conf[mod.to_sym] || {}
    end
  end
end

action :remove do
  systemd_unit "#{apache_platform_service_name}.service" do
    action [:stop, :disable]
  end

  Array(new_resource.modules).each do |mod|
    apache2_module mod do
      mod_conf new_resource.mod_conf[mod.to_sym] || {}
      action :delete
    end
  end

  package [new_resource.apache_pkg, perl_pkg] do
    action :remove
  end

  if platform_family?('suse')
    package %w(apache2-event apache2-prefork apache2-worker) do
      action :remove
    end
  end

  [apache_dir, new_resource.log_dir, cache_dir, lock_dir].uniq.each do |path|
    directory path do
      recursive true
      action :delete
    end
  end

  %w(a2ensite a2dissite a2dismod a2enconf a2disconf).each do |script|
    link "/usr/sbin/#{script}" do
      action :delete
    end
  end

  ['/usr/sbin/a2enmod', '/usr/local/bin/apache2_module_conf_generate.pl',
   "/etc/sysconfig/#{apache_platform_service_name}"].each do |path|
    file path do
      backup false
      action :delete
    end
  end
end

action_class do
  include Apache2::Cookbook::Helpers

  def suse_mpm_package(package_name, remove:)
    package package_name

    remove.each do |old_package|
      package old_package do
        action :remove
        only_if "rpm -q #{old_package}"
      end
    end
  end
end
