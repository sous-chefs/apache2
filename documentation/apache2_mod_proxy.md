# apache2_mod_proxy

[Back to resource list](../README.md#resources)

Installs apache2 module `mod_proxy`.

See [mod_proxy](https://httpd.apache.org/docs/trunk/mod/mod_proxy.html) for further documentation.

## Actions

| Action | Description |
| --- | --- |
| `:create` | Creates or updates the managed configuration. Default action. |
| `:delete` | Removes owned artifacts; see Removal below. |


## Properties

| Name                | Type   | Default      | Description                                                                           | Allowed Values    |
| ------------------- | ------ | ------------ | ------------------------------------------------------------------------------------- | ----------------- |
| proxy_requests      | String | `Off`        |                                                                                       |                   |
| require             | String | `all denied` | [See mod_proxy access](https://httpd.apache.org/docs/trunk/mod/mod_proxy.html#access) |                   |
| add_default_charset | String | `off`        | Add the default Charachter set                                                        |                   |
| proxy_via           | String | `On`         | Enable/disable the handling of HTTP/1.1 "Via:" headers.                               | Off On Full Block |

## Removal

`:delete`: Removes the generated module configuration file and its enabled configuration link. The module binary and load configuration are retained.

```ruby
apache2_mod_proxy 'default' do
  action :delete
end
```

## Migration for forward proxies

Reverse proxies retain `ProxyRequests Off` and need no additional flag. A [forward proxy](https://httpd.apache.org/docs/2.4/mod/mod_proxy.html#proxyrequests) relays requests to client-selected destinations. Review permitted clients and restrict outbound connections before enabling it.

To retain an intentional forward proxy, set `allow_forward_proxy` to `true` alongside `proxy_requests 'On'`. The flag defaults to `false`. Supply a `require` rule of `local`, `ip` followed by specific IP addresses or CIDR networks, or `all denied` to deny access. Unrestricted rules are rejected even when the flag is set.

```ruby
apache2_module 'proxy' do
  mod_conf proxy_requests: 'On', allow_forward_proxy: true, require: 'ip 192.0.2.0/24'
end
```

Enabling `proxy_connect` separately requires [explicit acknowledgement](apache2_module.md#migration-for-guarded-modules). Custom module templates are responsible for their own access controls.
