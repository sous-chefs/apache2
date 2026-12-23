# apache2_wsgi_application

Create a port 80 virtual host with its own mod_wsgi daemon process group.
Install Apache and mod_wsgi first. Prepare the script and any virtual environment
using the Python version that mod_wsgi was built against.

```ruby
apache2_wsgi_application 'shop' do
  server_name 'shop.example.org'
  script '/srv/shop/site.wsgi'
  python_home '/srv/shop/env'
  processes 2
  threads 8
  notifies :reload, 'apache2_service[default]'
end
```

The application name identifies the process group. The default action
`:create` requires a server name and an absolute .wsgi script path.
The default is one process with five threads. Omit `python_home` to use
the system Python. Apache validates the configuration on every converge before the delayed
reload. Use `:delete` to remove the site configuration and retain the
script, virtual environment and shared module.
