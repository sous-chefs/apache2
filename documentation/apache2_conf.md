# apache2_conf

[Back to resource list](../README.md#resources)

Accepts a name with or without the `.conf` suffix. Enabling writes the
template in `conf-available` or the supplied path and repairs missing,
incorrect or dangling links in `conf-enabled`. Disabling removes the link
and retains the template.

## Actions

| Action | Description |
| --- | --- |
| `:enable` | Enables the managed site or configuration. Default action. |
| `:disable` | Disables the managed configuration. |
| `:delete` | Removes owned artifacts; see Removal below. |


## Properties

| Name              | Type   | Default                                                              | Description                                                                        |
|-------------------|--------|----------------------------------------------------------------------|------------------------------------------------------------------------------------|
| path              | String | `"#{apache_dir}/conf-available"`                                     | Path to the conf-available directory                                               |
| root_group        | String | `node['root_group']`                                                 | Platform based default for the templates root group.                               |
| template_cookbook | String | apache2                                                              | Cookbook to source the template from.  Override this to provide your own template. |
| options           | Hash   | server_tokens: 'Prod', server_signature: 'Off', trace_enable: 'Off', | Hash of key-value pairs to pass to the template (useful for overridden templates)  |

### Examples

Place and enable the example conf:

```ruby
apache2_conf 'example'
```

Disable the example conf:

```ruby
apache2_conf 'example' do
  action :disable
end
```

Place the example conf, which has a different path than the default (conf-*):

```ruby
apache2_conf 'example' do
  path '/random/example/path'
end
```

Use a custom template with discrete variables:

```ruby
apache2_conf 'my_custom_conf' do
  template_cookbook 'my_cookbook'
  options(
    index_ignore: ". .secret *.gen"
    index_charset: "UTF-8"
  )
end
```

## Removal

`:delete`: Removes the generated configuration file and enabled link.

```ruby
apache2_conf 'default' do
  action :delete
end
```

## Using a shared template

Set the optional `source` string to render a named snippet using a different template from `template_cookbook`. Omitting it keeps the default filename lookup.

```ruby
apache2_conf 'frontend' do
  source 'frontend-policy.conf.erb'
  template_cookbook 'my_web_app'
end
```
