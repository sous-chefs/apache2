# apache2_php_fpm_site

Serve PHP files from a named virtual host through an existing PHP-FPM Unix
socket. Install Apache and PHP-FPM first. Manage the pool, document root,
socket permissions and listener separately.

```ruby
apache2_module 'proxy'
apache2_module 'proxy_fcgi'

apache2_php_fpm_site 'shop' do
  server_name 'shop.example.org'
  document_root '/srv/shop/public'
  socket '/run/php/shop.sock'
  port 80
  notifies :reload, 'apache2_service[default]'
end
```

The default action `:create` requires a server name, document root and
absolute socket path. The port defaults to 80. The handler applies to
`.php` files under the document root. Directory listings and overrides
are disabled. Apache checks configuration on every converge and rejects
a missing proxy_fcgi module.

Use `:delete` with the same resource name to remove the site configuration.
The application files, PHP-FPM pool and shared modules stay in place.
