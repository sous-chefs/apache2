# apache2_mod_wsgi

[Back to resource list](../README.md#resources)

Enables apache2 module `mod_wsgi`.

This resource will install and enable the Apache WSGI module. See `apache_mod_wsgi_package` for the platform-specific module package. By default it installs WSGI for Python 3 if available for the platform, otherwise falls back to Python 2. If installing Python and mod_wsgi outside of this resource, you should set `install_package` to `false` to avoid a possible version conflict.

**Note: call this resource directly, not through `apache2_module`!**
This resource will call `_module` with the correct identifiers for you.

## Actions

| Action | Description |
| --- | --- |
| `:create` | Creates or updates the managed configuration. Default action. |
| `:delete` | Removes owned artifacts; see Removal below. |

## Properties

| Name            | Type   | Default                    | Description                                       |
| --------------- | ------ | -------------------------- | ------------------------------------------------- |
| module_name     | String | `wsgi_module`              | The name of the wsgi module.                      |
| so_filename     | String | `apache_mod_wsgi_filename` | The filename of the module object.                |
| package_name    | String | `apache_mod_wsgi_package`  | The package that contains the WSGI module itself. |
| install_package | Bool   | `true`                     | Whether to install the WSGI module package.       |

## Removal

`:delete`: Removes the WSGI module configuration and links, and removes package_name when install_package is true.

```ruby
apache2_mod_wsgi 'default' do
  action :delete
end
```

## Amazon Linux 2023

The distribution repositories lack mod_wsgi. Set `install_method 'source'`
to compile the pinned PyPI release with the system Python and Apache headers.
This mode manages mod_wsgi.so directly. Use the same method on deletion.
The default `package` method continues to support custom package names.

The source installation records ownership after a successful build.
Creation and deletion stop before changing the module configuration if an
existing module lacks the cookbook's ownership marker.
