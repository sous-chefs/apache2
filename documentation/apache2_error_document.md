# apache2_error_document

Serve custom error pages from local URLs while retaining the original HTTP
error status. Deploy the pages separately and make them accessible even
when the application fails.

```ruby
apache2_error_document 'orders' do
  location '/orders/'
  documents 404 => '/errors/missing.html', 503 => '/errors/offline.html'
  notifies :reload, 'apache2_service[default]', :delayed
end
```

The location defaults to `/` across all virtual hosts. Use HTTP error codes
supported by your server as integer keys and local URL paths as values.
Use a unique alphanumeric name with optional underscores and hyphens.

The default `:enable` action writes and links `errors-NAME.conf`.
Use `:disable` to unlink it or `:delete` to also remove the snippet.
These actions leave the content files in place.
