# apache2_module

Enable or disable an Apache module in `#{apache_dir/mods-available` by calling `a2enmod` or `a2dismod` to manage the symbolic link in `#{apache_dir}/mods-enabled`. If the module has a configuration file, a template should be created in the cookbook where the definition is used. See **Examples**.

## Actions

| Action | Description |
| --- | --- |
| `:enable` | Enables the managed site or configuration. Default action. |
| `:disable` | Disables the managed configuration. |
| `:delete` | Removes owned artifacts; see Removal below. |


## Properties

| Name              | Type    | Default                   | Description                                                                                                  |
| ----------------- | ------- | ------------------------- | ------------------------------------------------------------------------------------------------------------ |
| name              | String  |                           | Name of the module enabled or disabled with the `a2enmod` or `a2dismod` scripts.                             |
| mod_name          | String  | `#mod_{name}.so`          | Filename of the module. Override if the module has a different filename the the default.                     |
| identifier        | String  | `#{name}_module`          | String to identify the module for the `LoadModule` directive.                                                |
| conf              | Boolean | has_config?               | The default is set by the config_file? helper. Override to set whether the module should have a config file. |
| template_cookbook | String  | apache2                   | Cookbook to source the template from.  Override this to provide your own template.                           |
| mod_conf          | Hash    | {}                        | Varables to pass to the config file template.                                                                |

## Examples

Enable the ssl module, which also has a configuration template in `templates/default/mods/ssl.conf.erb`. Simply call the resource. The cookbook contains a list of modules in `library/helpers.rb`  in the `#config_file?` method.

```ruby
apache2_module "ssl"
```

Enable the php5 module, which has a different filename than the module default:

```ruby
apache2_module "php5" do
  mod_name "libphp5.so"
end
```

Disable a module:

```ruby
apache2_module "disabled_module" do
  action :disable
end
```

Enable a module with a custom template from the `foo` cookbook:

```ruby
apache2_module "module_name" do
  conf true
  template_cookbook 'foo'
end
```

See `test/cookbooks/test/recipes/` for many more examples of `apache2_module`.

## Removal

`:delete`: Removes the module .conf and .load files and their enabled links. For built-in module configuration, deletion also invokes the matching module resource cleanup. It does not uninstall externally managed packages or remove external module binaries. Use the package-specific resource to remove a packaged module.

```ruby
apache2_module 'default' do
  action :delete
end
```

## Additional properties

| Property | Type | Default | Description |
| --- | --- | --- | --- |
| `path` | String | `platform module directory + mod_name` | Full path to the module shared object. |
| `apache_service_notification` | Symbol | Unset | Set explicitly to :reload or :restart to notify apache2_service[default] on changes at the end of the run. Omit to manage notifications yourself. |

## Migration for guarded modules

Enabling `info`, `dumpio`, `example` or `proxy_connect` now requires `acknowledge_risk true` on that module. The guard also checks the declared module filename, path and identifier. Disabling or deleting a module needs no acknowledgement.

| Module | Review before enabling |
| --- | --- |
| [info](https://httpd.apache.org/docs/2.4/mod/mod_info.html) | Restrict server information to administrators. It can disclose configuration details. |
| [dumpio](https://httpd.apache.org/docs/2.4/mod/mod_dumpio.html) | Diagnostic logging can capture request and response contents. Limit its use and protect logs. |
| example | Example handlers are for development. Leave them disabled on production servers. |
| [proxy_connect](https://httpd.apache.org/docs/2.4/mod/mod_proxy_connect.html) | CONNECT permits tunnelling. Restrict client access and destination ports before enabling it. |

```ruby
apache2_module 'info' do
  acknowledge_risk true
  mod_conf info_allow_list: %w(127.0.0.1 ::1)
end
```

Custom templates remain responsible for restricting access. For modules declared through [apache2_install](apache2_install.md), acknowledge each name in `acknowledged_modules` instead. The acknowledgement does not enable the module by itself.

### External module paths

A `path` outside the distribution's module directory also requires explicit acknowledgement. Use an absolute path without whitespace. Check the publisher, artifact integrity, permissions and compatibility with the installed Apache version before loading a third-party module.

```ruby
apache2_module 'vendor' do
  path '/opt/vendor/mod_vendor.so'
  acknowledge_risk true
end
```

The guard checks the declared path. It does not verify binary contents, resolve distribution symlinks or inspect unmanaged `LoadModule` directives. The standard PHP, WSGI and CAS integrations use the distribution module directory and need no extra setting.
