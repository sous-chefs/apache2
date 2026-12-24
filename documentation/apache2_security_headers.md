# apache2_security_headers

Set response headers for a literal URL path across virtual hosts. Declare `apache2_install` first. The default `:enable` action enables `mod_headers` and creates a named configuration snippet.

```ruby
apache2_security_headers 'portal' do
  location '/portal'
  content_security_policy(
    'default-src' => ["'self'"],
    'img-src' => ["'self'", 'https://cdn.example.org'],
    'object-src' => ["'none'"],
    'frame-ancestors' => ["'none'"]
  )
  report_only true
  notifies :reload, 'apache2_service[default]'
end
```

## Response headers

The default `headers` hash sets `X-Content-Type-Options` to `nosniff` and `Referrer-Policy` to `strict-origin-when-cross-origin`. Supplying a hash replaces the defaults. Use `headers({})` to manage CSP alone.

```ruby
apache2_security_headers 'downloads' do
  location '/downloads'
  headers(
    'X-Content-Type-Options' => 'nosniff',
    'X-Frame-Options' => 'DENY',
    'Referrer-Policy' => 'no-referrer'
  )
  notifies :reload, 'apache2_service[default]'
end
```

Supported names also include `Strict-Transport-Security`, `Permissions-Policy`, `Cross-Origin-Opener-Policy`, `Cross-Origin-Resource-Policy` and `Cross-Origin-Embedder-Policy`. Use literal values. Apache expressions and format substitutions are unsupported. Each managed header replaces upstream values using the [two mod_headers response tables](https://httpd.apache.org/docs/2.4/mod/mod_headers.html#header), including on error responses.

## Content Security Policy

Set `content_security_policy` to a hash of lowercase directive names and source arrays. Supply each token separately, including single quotes around CSP keywords. An empty array emits a directive without arguments. Review the policy against your application before enforcing it.

The default is enforcement. Set `report_only true` for a report-only header instead. Reporting destinations must be supplied separately. The resource manages only the selected CSP header.

Use `:disable` to unlink a snippet or `:delete` to remove it as well. Both leave the shared headers module enabled.
