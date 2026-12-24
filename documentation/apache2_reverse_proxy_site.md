# apache2_reverse_proxy_site

Serve a named virtual host through one or more backends. Install Apache and load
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

The default action `:create` requires a server name and a default backend.
Requests to the site root map to the supplied backend path. The resource
adds a trailing slash, rewrites backend redirects with ProxyPassReverse and
disables forward proxying. By default Apache uses the backend Host header.
Set `preserve_host true` to pass through the incoming Host header.

The port defaults to 80. Apache checks configuration on each converge.
Use `:delete` with the same resource name to remove the site configuration.
The backend and shared modules stay in place.

## HTTPS backends and timeouts

Load mod_ssl and provision the trusted CA bundle before configuring an
HTTPS backend. Supply the certificate hostname in the backend URL.
Apache checks the certificate chain, hostname and expiration. The proxy
accepts a verification depth of five. These settings affect the upstream
connection only. Configure the client-facing listener separately.

```ruby
apache2_reverse_proxy_site 'secure' do
  server_name 'secure.example.org'
  backend 'https://upstream.example.org:8443/api/'
  backend_ca_file '/etc/ssl/ca.pem'
  proxy_timeout 25
  notifies :reload, 'apache2_service[default]'
end
```

The CA file is required if any backend uses HTTPS or WSS and rejected otherwise. On either scheme
set `proxy_timeout` in positive whole seconds to override Apache's inherited
[ProxyTimeout](https://httpd.apache.org/docs/2.4/mod/mod_proxy.html#proxytimeout)
for this host. See the [mod_ssl documentation](https://httpd.apache.org/docs/2.4/mod/mod_ssl.html#sslproxyverify)
for upstream certificate checks.

## Path routing and WebSockets

`paths` maps URL prefixes to upstream URLs. Start and end each prefix with
a slash. Apache checks the longest prefixes first and uses `backend` for all
other requests. The resource appends a slash to each backend path and sets
both `ProxyPass` and `ProxyPassReverse`. It rejects dot segments.

Use `ws://` or `wss://` to proxy a WebSocket connection. Load
`proxy_wstunnel` in addition to `proxy` and `proxy_http`. For a
`balancer://` URL, define the [worker group](apache2_mod_proxy_balancer.md)
before creating the virtual host.

```ruby
apache2_module 'proxy_wstunnel'

apache2_reverse_proxy_site 'app' do
  server_name 'app.example.org'
  backend 'http://127.0.0.1:8000'
  paths '/api/' => 'http://127.0.0.1:8001/v1/',
        '/api/events/' => 'ws://127.0.0.1:9000/stream/'
end
```

With these settings, `/api/events/chat` goes to `/stream/chat` on port 9000.
A request to `/api/events` without the final slash follows the `/api/` rule.
