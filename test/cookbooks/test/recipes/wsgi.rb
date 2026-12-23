# frozen_string_literal: true

extend Apache2::Cookbook::Helpers

apt_update 'update'

apache_helpers = self

directory "#{apache_dir}/conf.modules.d" do
  recursive true
end

file "#{apache_dir}/conf.modules.d/local-site.conf" do
  content "# Preserve local configuration\n"
  action :create_if_missing
end

apache2_install 'default' do
  mpm 'prefork'
  notifies :restart, 'apache2_service[default]'
end

apache2_mod_wsgi '' do
  install_method 'source' if platform_family?('amazon')
  notifies :reload, 'apache2_service[default]'
end

app_dir = '/var/www/wsgi_site/htdocs'
wsgi_dir = '/var/www/wsgi_site/wsgi-scripts'

directory app_dir do
  recursive true
end

directory wsgi_dir do
  recursive true
end

cookbook_file "#{wsgi_dir}/test.wsgi" do
  notifies :reload, 'apache2_service[default]'
end

apache2_default_site 'wsgi_site' do
  default_site_name 'wsgi_site'
  template_cookbook 'test'
  template_source 'wsgi_site.conf.erb'
  variables(
    server_name: '127.0.0.1',
    document_root: app_dir,
    wsgi_root: wsgi_dir,
    log_dir: lazy { apache_helpers.default_log_dir },
    site_name: 'wsgi_site'
  )
  notifies :reload, 'apache2_service[default]'
end

apache2_site 'wsgi_site' do
  notifies :reload, 'apache2_service[default]'
end

apache2_site '000-default' do
  notifies :reload, 'apache2_service[default]'
  action :disable
end

%w(shop news).each do |app|
  apache2_wsgi_application app do
    server_name "#{app}.example.test"
    script "#{wsgi_dir}/test.wsgi"
    threads 2
    notifies :reload, 'apache2_service[default]'
  end
end

apache2_service 'default' do
  action %i(enable start)
end
