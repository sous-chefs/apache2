# apache2_brotli

Enable Brotli compression for public static content at a URL path across
all virtual hosts. Install the distribution packages containing
`mod_filter` and `mod_brotli` first. Use an explicit `location` that serves
public files. Keep sensitive responses outside the compressed path.

```ruby
apache2_brotli 'assets' do
  location '/assets/'
  mime_types %w(text/css text/javascript image/svg+xml)
  notifies :reload, 'apache2_service[default]', :delayed
end
```

Clients request Brotli with `Accept-Encoding: br`. The default MIME types
are `text/css`, `text/javascript`, `application/javascript` and `image/svg+xml`.
Use a unique alphanumeric name with optional underscores and hyphens.

The default `:enable` action enables both modules and writes and links
`brotli-NAME.conf`. Use `:disable` to unlink it or `:delete` to also
remove the snippet. The modules remain enabled for other configurations.
