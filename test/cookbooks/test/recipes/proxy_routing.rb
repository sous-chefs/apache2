# frozen_string_literal: true

# Debian 12 fixture with a dedicated loopback FPM pool.
include_recipe 'test::basic_site'

package %w(curl php8.2-fpm python3)

file '/etc/php/8.2/fpm/pool.d/proxy.conf' do
  content <<~CONF
    [proxy]
    user = www-data
    group = www-data
    listen = 127.0.0.1:9010
    listen.allowed_clients = 127.0.0.1
    pm = ondemand
    pm.max_children = 2
  CONF
  notifies :restart, 'service[php8.2-fpm]', :delayed
end

service 'php8.2-fpm' do
  action [:enable, :start]
end

directory '/var/www/fpm-site'
file '/var/www/fpm-site/index.php' do
  content '<?php echo "Hello from TCP"; ?>'
end

%w(proxy_fcgi proxy_wstunnel slotmem_shm).each do |mod|
  apache2_module mod do
    notifies :restart, 'apache2_service[default]'
  end
end

apache2_module 'proxy_balancer' do
  mod_conf(
    balancer_name: 'workers',
    members: %w(http://127.0.0.1:80),
    health_check_path: '/',
    health_check_interval: 5
  )
  notifies :restart, 'apache2_service[default]'
end

%w(lbmethod_byrequests proxy_hcheck).each do |mod|
  apache2_module mod do
    notifies :restart, 'apache2_service[default]'
  end
end

apache2_php_fpm_site 'shop' do
  server_name 'shop.example.test'
  document_root '/var/www/fpm-site'
  tcp_host '127.0.0.1'
  tcp_port 9010
  notifies :reload, 'apache2_service[default]'
end

directory '/var/www/basic_site/api-v1'
file '/var/www/basic_site/api-v1/index.html' do
  content 'Hello from API'
end

apache2_reverse_proxy_site 'routes' do
  server_name 'routes.example.test'
  backend 'balancer://workers'
  paths '/api/' => 'http://127.0.0.1:80/api-v1/', '/api/live/' => 'ws://127.0.0.1:9292/'
  notifies :reload, 'apache2_service[default]'
end
