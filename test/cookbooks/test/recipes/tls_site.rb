# frozen_string_literal: true

include_recipe 'test::mod_ssl'

apache2_module 'http2' do
  notifies :restart, 'apache2_service[default]'
end

directory '/var/www/secure'

file '/var/www/secure/index.html' do
  content 'TLS site'
end

apache2_tls_site 'app' do
  server_name 'app.example.org'
  document_root '/var/www/secure'
  certificate_file '/etc/apache2/ssl/server.crt'
  key_file '/etc/apache2/ssl/server.key'
  http2 true
  notifies :reload, 'apache2_service[default]'
end

apache2_module 'proxy'
apache2_module 'proxy_http'

apache2_reverse_proxy_site 'staged' do
  server_name 'proxy.example.org'
  backend 'http://127.0.0.1:8081/'
  validate_before_replace true
  notifies :reload, 'apache2_service[default]'
end
