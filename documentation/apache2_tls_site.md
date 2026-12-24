# apache2_tls_site

Serve an HTTPS virtual host using an existing certificate chain and private
key. Install Apache with a listener on the selected port and load SSL first.
For HTTP/2, load mod_http2 and use an appropriate MPM such as event.

```ruby
apache2_tls_site 'app' do
  server_name 'app.example.org'
  document_root '/var/www/secure'
  certificate_file '/etc/ssl/app/fullchain.pem'
  key_file '/etc/ssl/app/privkey.pem'
  http2 true
  notifies :reload, 'apache2_service[default]', :delayed
end
```

The default port is 443. HTTP/2 is opt-in and keeps HTTP/1.1 available.
The document root allows public access and disables .htaccess overrides.
Keep private material outside it.

Chef stages the virtual host and checks the candidate against the other
enabled sites with Apache's syntax checker before atomic replacement.
This requires the cookbook's standard sites-enabled include. A failed check
leaves the existing configuration in place. Schedule a reload separately.
Validate certificate rotations separately when the site content is unchanged.

Use `action :delete` to remove the site configuration. Certificates, keys and
document roots remain in place.

The existing `apache2_reverse_proxy_site` and `apache2_php_fpm_site` resources
also support this preflight check with `validate_before_replace true`. They
retain their existing post-write check by default for custom configurations.
