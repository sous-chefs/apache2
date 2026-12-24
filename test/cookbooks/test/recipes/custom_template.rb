# frozen_string_literal: true

apt_update 'update'

apache2_install 'default_install' do
  template_cookbook 'test'
  error_log lazy { "#{default_log_dir}/#{default_error_log}" }
  notifies :restart, 'apache2_service[default]'
end

apache2_site '000-default' do
  action :disable
  notifies :reload, 'apache2_service[default]'
end

apache2_default_site '' do
  action :enable
  notifies :reload, 'apache2_service[default]'
end

apache2_conf 'custom' do
  template_cookbook 'test'
  options(
    index_ignore: '. .secret *.gen',
    index_charset: 'UTF-8'
  )
  notifies :reload, 'apache2_service[default]'
end

apache2_service 'default' do
  action %i(enable start)
end

apache2_redirect 'legacy' do
  from_path '/legacy/'
  destination '/current/'
  status 307
  notifies :reload, 'apache2_service[default]'
end

extend Apache2::Cookbook::Helpers

file "#{default_docroot_dir}/chef-missing.html" do
  content 'Custom missing page'
  mode '0644'
end

apache2_error_document 'help' do
  location '/help/'
  documents 404 => '/chef-missing.html'
  notifies :reload, 'apache2_service[default]'
end

if platform_family?('debian')
  directory "#{default_docroot_dir}/assets"

  file "#{default_docroot_dir}/assets/style.css" do
    content 'body { color: navy; }' * 200
    mode '0644'
  end

  apache2_brotli 'assets' do
    location '/assets/'
    notifies :reload, 'apache2_service[default]'
  end
end

apache2_json_log 'help' do
  location '/help/'
  notifies :reload, 'apache2_service[default]'
end
