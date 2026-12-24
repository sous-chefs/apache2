# apache2_mod_proxy_balancer

[Back to resource list](../README.md#resources)

Manages the Apache `mod_proxy_balancer` configuration file.

## Actions

| Action | Description |
| --- | --- |
| `:create` | Creates or updates the managed configuration. Default action. |
| `:delete` | Removes owned artifacts; see Removal below. |

## Properties

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| status_location | String | `'/balancer-manager'` | URL path for the balancer manager status page. |
| set_handler | String | `'balancer-manager'` | Handler for the balancer manager location. |
| require | String | `'local'` | Access control for the balancer manager location. |

## Examples

```ruby
apache2_mod_proxy_balancer '' do
  require 'ip 127.0.0.1'
end
```

## Worker health checks

Add a named group of HTTP worker origins with `members`. Use the optional
`health_check_path` to probe each worker with HTTP GET. The
[Apache health check module](https://httpd.apache.org/docs/2.4/mod/mod_proxy_hcheck.html)
requires watchdog support. Enable `proxy` and `proxy_http` first.
For example, on Debian 12 with its built-in watchdog, enable the following
modules before configuring your proxy site and reloading Apache.

```ruby
apache2_module 'slotmem_shm'

apache2_module 'proxy_balancer' do
  mod_conf(
    balancer_name: 'workers',
    members: %w(http://127.0.0.1:8081 http://127.0.0.1:8082),
    health_check_path: '/ready',
    health_check_interval: 10,
    health_check_failures: 3,
    health_check_passes: 2
  )
end

apache2_module 'lbmethod_byrequests'
apache2_module 'proxy_hcheck'

apache2_reverse_proxy_site 'app' do
  server_name 'app.example.org'
  backend 'balancer://workers'
end
```

The module configuration manages one group. Its default `balancer_name`
is `cluster`. With no members it configures only the manager. Active health
checks are off until a path is provided. The check interval defaults to 30
seconds. The failure and recovery thresholds default to one check each.

## Removal

`:delete`: Removes the generated module configuration file and its enabled configuration link. The module binary and load configuration are retained.

```ruby
apache2_mod_proxy_balancer 'default' do
  action :delete
end
```
