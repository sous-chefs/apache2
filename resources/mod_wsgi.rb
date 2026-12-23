# frozen_string_literal: true

provides :apache2_mod_wsgi
unified_mode true
include Apache2::Cookbook::Helpers

property :name, String, default: ''

property :install_method, String, equal_to: %w(package source), default: 'package'

property :module_name, String,
         default: 'wsgi_module',
         description: 'Module name for the Apache WSGI module.'

property :so_filename, String,
         default: lazy { install_method == 'source' ? 'mod_wsgi.so' : apache_mod_wsgi_filename },
         description: 'Filename for the module executable.'

property :package_name, [String, Array],
         default: lazy { apache_mod_wsgi_package },
         description: 'Package that contains the Apache WSGI module itself'

property :install_package, [true, false],
         default: true,
         description: 'Whether to install the Apache WSGI module package'

action :create do
  if new_resource.install_method == 'source'
    validate_source_installation!

    package %w(gcc make httpd-devel python3-devel)
    archive = "#{Chef::Config[:file_cache_path]}/mod_wsgi-5.0.2.tar.gz"
    remote_file archive do
      source 'https://files.pythonhosted.org/packages/ca/4d/275853efa4d2a4efe1614aa0df06295e71f2082cebccc4d40d0f0a551c24/mod_wsgi-5.0.2.tar.gz'
      checksum '6fe5557c3ef25c184c2c994905fe52be1c06ae5c46235ecafe558e84789e2159'
    end

    archive_file archive do
      destination "#{Chef::Config[:file_cache_path]}/apache2-wsgi"
    end

    file source_marker do
      content "5.0.2\n"
      action :nothing
    end

    execute 'compile mod_wsgi' do
      command 'sh ./configure --with-python=/usr/bin/python3 && make && make install'
      cwd "#{Chef::Config[:file_cache_path]}/apache2-wsgi/mod_wsgi-5.0.2"
      creates source_module
      notifies :create, "file[#{source_marker}]", :immediately
    end
  elsif new_resource.install_package
    package new_resource.package_name
  end

  # The distribution run symlink traverses a root-only ServerRoot.
  if platform_family?('amazon', 'rhel', 'fedora')
    file "#{apache_dir}/conf-enabled/wsgi-sockets.conf" do
      content "WSGISocketPrefix #{default_run_dir}/wsgi\n"
      mode '0644'
    end
  end

  apache2_module 'wsgi' do
    identifier new_resource.module_name
    mod_name new_resource.so_filename
  end
end

action :delete do
  validate_source_installation! if new_resource.install_method == 'source'

  if platform_family?('amazon', 'rhel', 'fedora')
    file "#{apache_dir}/conf-enabled/wsgi-sockets.conf" do
      action :delete
    end
  end

  apache2_module 'wsgi' do
    action :delete
  end

  if new_resource.install_method == 'source'
    if ::File.exist?(source_marker)
      file source_module do
        action :delete
      end

      file source_marker do
        action :delete
      end
    end
  elsif new_resource.install_package
    package new_resource.package_name do
      action :remove
    end
  end
end

action_class do
  include Apache2::Cookbook::Helpers

  def validate_source_installation!
    raise ArgumentError, 'Source builds are supported on Amazon Linux only' unless platform_family?('amazon')
    raise ArgumentError, 'Source builds require mod_wsgi.so' unless new_resource.so_filename == 'mod_wsgi.so'

    if ::File.exist?(source_module) && !::File.exist?(source_marker)
      raise "No ownership marker for #{source_module}"
    end
  end

  def source_module
    "#{apache_libexec_dir}/mod_wsgi.so"
  end

  def source_marker
    "#{source_module}.apache2-source"
  end
end
