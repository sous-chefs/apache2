# frozen_string_literal: true

provides :apache2_conf
unified_mode true
include Apache2::Cookbook::Helpers

use '_partial/_common'

property :path, String,
         default: lazy { "#{apache_dir}/conf-available" },
         description: 'Path to the conf-available directory'

property :source, String,
         description: 'Template source to use instead of the default filename'

property :options, Hash,
         default: {
           server_tokens: 'Prod',
           server_signature: 'Off',
           trace_enable: 'Off',
         },
         description: 'A hash to pass to the template'

action :enable do
  verify_enabled_path!
  template available_path do
    cookbook new_resource.template_cookbook
    source new_resource.source if new_resource.source
    owner 'root'
    group new_resource.root_group
    backup false
    mode '0644'
    variables new_resource.options.merge({ apache_dir: apache_dir })
  end

  target = available_path
  link enabled_path do
    to target
  end
end

action :disable do
  path = enabled_path
  link path do
    action :delete
    only_if { ::File.symlink?(path) }
  end
end

action :delete do
  path = enabled_path
  link path do
    action :delete
    only_if { ::File.symlink?(path) }
  end

  file available_path do
    backup false
    action :delete
  end
end

action_class do
  include Apache2::Cookbook::Helpers

  def verify_enabled_path!
    if ::File.exist?(enabled_path) && !::File.symlink?(enabled_path)
      raise ArgumentError, "Refusing to replace non-link #{enabled_path}"
    end
  end

  def conf_filename
    "#{new_resource.name.delete_suffix('.conf')}.conf"
  end

  def available_path
    ::File.join(new_resource.path, conf_filename)
  end

  def enabled_path
    ::File.join(apache_dir, 'conf-enabled', conf_filename)
  end
end
