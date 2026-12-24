# apache2_access and apache2_htpasswd

Limit a URL path to specific addresses, authenticated users or both. The snippet applies across virtual hosts. Keep the default authentication and authorization modules from `apache2_install` enabled.

```ruby
apache2_htpasswd 'staff' do
  users lazy { web_team_password_hashes }
end

apache2_access 'reports' do
  location '/reports'
  allow %w(192.0.2.0/24 2001:db8:1::/48)
  htpasswd 'staff'
  realm 'Staff reports'
  notifies :reload, 'apache2_service[default]'
end
```

## Password files

The default `:create` action on `apache2_htpasswd` manages the entire file. In the example, your wrapper supplies a hash of usernames to precomputed bcrypt password hashes through `web_team_password_hashes`. Generate each hash with `htpasswd -nB username` and supply only the part after the colon. Store the hashes in your secrets provider. Use HTTPS for Basic authentication.

The password file lives in a sibling of the Apache configuration directory, for example `/etc/apache2-passwords/.htpasswd-staff`. The file is owned by root and readable by the Apache group (mode `0640`). Set `group` when using a custom worker group. On hosts with mandatory access controls, allow the Apache worker to read this file. The directory remains when `:delete` removes a file.

## Access policies

The default `:enable` action accepts a literal absolute URL `location` and at least one restriction. `allow` accepts IPv4 or IPv6 addresses and CIDR networks. Any listed address can match. `htpasswd` refers to an `apache2_htpasswd` resource by name. Both checks must succeed when supplied together. The default realm is `Restricted`.

The snippet uses [AuthMerging And](https://httpd.apache.org/docs/2.4/mod/mod_authz_core.html#authmerging) with preceding policies. Check later matching sections for overrides. Use `:disable` to unlink a snippet or `:delete` to unlink and remove it. Remove dependent policies before deleting a password file and reload the service after policy changes.
