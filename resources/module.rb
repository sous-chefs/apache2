# frozen_string_literal: true

provides :apache2_module
unified_mode true
include Apache2::Cookbook::Helpers

property :acknowledge_risk, [true, false], default: false,
                                           description: 'Explicitly accept the risk of enabling a guarded module or loading an external binary.'

property :mod_name, String,
         default: lazy { "mod_#{name}.so" },
         description: 'The full name of the file'

property :path, String,
         default: lazy { "#{apache_libexec_dir}/#{mod_name}" },
         description: 'Absolute path to the module shared object.'

property :identifier, String,
         default: lazy { "#{name}_module" },
         description: 'String to identify the module for the `LoadModule` directive'

property :mod_conf, Hash,
        default: {},
        description: 'Pass properties to apache2_mod_<name> and config file template'

property :conf, [true, false],
         default: lazy { config_file?(name) },
         description: 'The default is set by the config_file? helper. Override to set whether the module should have a config file'

property :template_cookbook, String,
         default: '',
         description: 'Cookbook to source the config file template from'

property :apache_service_notification, Symbol,
         equal_to: %i( reload restart ),
         default: :reload,
         description: 'Service notification for apache2 service, accepts reload or restart.'

def after_created
  super
  notifies apache_service_notification, 'apache2_service[default]', :delayed if property_is_set?(:apache_service_notification)
end

action :enable do
  guarded = Apache2::Cookbook::ModulePolicy.guarded_name(new_resource.name, new_resource.mod_name, new_resource.path, new_resource.identifier)
  if guarded && !new_resource.acknowledge_risk
    raise ArgumentError, "Review the risks of mod_#{guarded} and set acknowledge_risk true before enabling it"
  end

  path = new_resource.path
  unless path.start_with?('/') && !path.match?(/[[:space:][:cntrl:]]/)
    raise ArgumentError, 'Use an absolute module path without whitespace or control characters'
  end
  if ::File.dirname(path) != apache_libexec_dir && !new_resource.acknowledge_risk
    raise ArgumentError, "Review module binaries outside #{apache_libexec_dir} and set acknowledge_risk true before enabling them"
  end

  # Create apache2_mod_resource if we want it configured
  if new_resource.conf
    # manage template directly if using template from external cookbook since no mod_ resource for it, probably
    if !new_resource.template_cookbook.empty?
      template ::File.join(apache_dir, 'mods-available', "#{new_resource.name}.conf") do
        source "mods/#{new_resource.name}.conf.erb"
        cookbook new_resource.template_cookbook
        variables new_resource.mod_conf
      end
    else
      declare_resource("apache2_mod_#{new_resource.name}".to_sym, 'default') do
        new_resource.mod_conf.each { |k, v| send(k, v) }
      end
    end
  end

  file ::File.join(apache_dir, 'mods-available', "#{new_resource.name}.load") do
    content "LoadModule #{new_resource.identifier} #{new_resource.path}\n"
    mode '0644'
  end

  execute "a2enmod #{new_resource.name}" do
    command "/usr/sbin/a2enmod #{new_resource.name}"
    not_if { mod_enabled?(new_resource) }
  end
end

action :disable do
  execute "a2dismod #{new_resource.name}" do
    command "/usr/sbin/a2dismod #{new_resource.name}"
    only_if { mod_enabled?(new_resource) }
  end
end

action :delete do
  if new_resource.conf && new_resource.template_cookbook.empty?
    declare_resource("apache2_mod_#{new_resource.name}".to_sym, 'default') do
      new_resource.mod_conf.each { |key, value| send(key, value) }
      action new_resource.name == 'auth_cas' ? :remove : :delete
    end
  end

  %w(conf load).each do |extension|
    link ::File.join(apache_dir, 'mods-enabled', "#{new_resource.name}.#{extension}") do
      action :delete
    end

    file ::File.join(apache_dir, 'mods-available', "#{new_resource.name}.#{extension}") do
      backup false
      action :delete
    end
  end
end

action_class do
  include Apache2::Cookbook::Helpers
end
