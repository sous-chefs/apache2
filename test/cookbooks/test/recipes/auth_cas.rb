# frozen_string_literal: true

extend Apache2::Cookbook::Helpers

apt_update 'update'

apache2_install 'default' do
  mpm 'prefork'
  notifies :restart, 'apache2_service[default]'
end

apache2_mod_auth_cas 'default' do
  # EL10 uses the v1.3 source build with PCRE2.
  install_method 'package' if platform_family?('rhel') && node['platform_version'].to_i < 10
  directives(
    'CASCookiePath' => "#{cache_dir}/mod_auth_cas/"
  )
  notifies :reload, 'apache2_service[default]'
end

directory '/var/www'

file '/var/www/cas-test.txt' do
  content 'CAS test'
end

file "#{apache_dir}/conf-enabled/cas-test.conf" do
  content <<~CONF
    Alias /cas-test /var/www/cas-test.txt
    <Location /cas-test>
      AuthType CAS
      AuthName "CAS test"
      Require valid-user
    </Location>
  CONF
  notifies :reload, 'apache2_service[default]'
end

apache2_service 'default' do
  action %i(enable start)
end
