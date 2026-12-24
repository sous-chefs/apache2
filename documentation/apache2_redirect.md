# apache2_redirect

Redirect a URL prefix across virtual hosts through the default `alias` module.
Apache appends the unmatched suffix to the destination. Keep the trailing
slash consistent on both sides and avoid overlapping prefixes or loops.

```ruby
apache2_redirect 'docs' do
  from_path '/manual/'
  destination 'https://docs.example.org/guide/'
  status 308
  notifies :reload, 'apache2_service[default]', :delayed
end
```

Use a local path or an HTTP or HTTPS destination without a query, fragment or
credentials. The status defaults to 302. Other choices are 301, 303, 307 and
308. Use a unique alphanumeric name with optional underscores and hyphens.

The default `:enable` action writes and links `redirect-NAME.conf`.
Use `:disable` to unlink it or `:delete` to remove the snippet as well.
