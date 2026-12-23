# apache2_reverse_proxy_site

Serve a named virtual host through an HTTP backend. Install Apache and load
the proxy and proxy_http modules first. Configure the listener separately.

```ruby
apache2_module 'proxy'
apache2_module 'proxy_http'

apache2_reverse_proxy_site 'api' do
  server_name 'api.example.org'
  backend 'http://127.0.0.1:8080/api/'
  port 80
  preserve_host false
  notifies :reload, 'apache2_service[default]'
end
```

The default action `:create` requires a server name and HTTP backend.
Requests to the site root map to the supplied backend path. The resource
adds a trailing slash, rewrites backend redirects with ProxyPassReverse and
disables forward proxying. By default Apache uses the backend Host header.
Set `preserve_host true` to pass through the incoming Host header.

The port defaults to 80. Apache checks configuration on each converge.
Use `:delete` with the same resource name to remove the site configuration.
The backend and shared modules stay in place.
