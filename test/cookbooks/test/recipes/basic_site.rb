# frozen_string_literal: true

extend Apache2::Cookbook::Helpers

apt_update 'update'

apache_helpers = self

apache2_install 'default' do
  notifies :restart, 'apache2_service[default]'
end

# Seed a dangling link only on the first converge.
link "#{apache_dir}/conf-enabled/local-example.conf" do
  to "#{apache_helpers.apache_dir}/conf-available/missing.conf"
  not_if { ::File.symlink?("#{apache_helpers.apache_dir}/conf-enabled/local-example.conf") }
end

apache2_conf 'local-example.conf' do
  template_cookbook 'test'
end

apache2_module 'deflate' do
  apache_service_notification :reload
end

apache2_module 'headers' do
  notifies :reload, 'apache2_service[default]'
end

app_dir = '/var/www/basic_site'

directory app_dir do
  recursive true
  owner lazy { apache_helpers.default_apache_user }
  group lazy { apache_helpers.default_apache_group }
end

file "#{app_dir}/index.html" do
  content 'Hello World'
  owner   lazy { apache_helpers.default_apache_user }
  group   lazy { apache_helpers.default_apache_group }
end

apache2_default_site 'basic_site' do
  default_site_name 'basic_site'
  template_cookbook 'test'
  template_source 'basic_site.conf.erb'
  variables(
    server_name: '127.0.0.1',
    document_root: app_dir,
    log_dir: lazy { apache_helpers.default_log_dir },
    site_name: 'basic_site'
  )
  notifies :reload, 'apache2_service[default]'
end

apache2_default_site 'disabled_site' do
  default_site_name 'disabled_site'
  site_action :disable
  template_cookbook 'test'
  template_source 'basic_site.conf.erb'
  variables(
    server_name: '127.0.0.1',
    document_root: app_dir,
    log_dir: lazy { apache_helpers.default_log_dir }
  )
  notifies :reload, 'apache2_service[default]'
end

apache2_site '000-default' do
  action :disable
  notifies :reload, 'apache2_service[default]'
end

apache2_module 'proxy'
apache2_module 'proxy_http'

apache2_reverse_proxy_site 'frontend' do
  server_name 'frontend.example.test'
  backend 'http://127.0.0.1:80/'
  notifies :reload, 'apache2_service[default]'
end

apache2_service 'default' do
  action %i(enable start)
end
