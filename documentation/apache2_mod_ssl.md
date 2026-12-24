# apache2_mod_ssl

[Back to resource list](../README.md#resources)

Manages the Apache `mod_ssl` configuration file and package.

## Actions

| Action | Description |
| --- | --- |
| `:create` | Creates or updates the managed configuration. Default action. |
| `:delete` | Removes owned artifacts; see Removal below. |

## Properties

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| mod_ssl_pkg | String | `'mod_ssl'` | Package name for mod_ssl (used on RHEL-family platforms). |
| pass_phrase_dialog | String | platform-specific | PassPhraseDialog directive. |
| session_cache | String | `'shmcb:/var/cache/mod_ssl/scache(512000)'` | SSLSessionCache directive. |
| session_cache_timeout | Integer | `300` | SSLSessionCacheTimeout in seconds. |
| cipher_suite | String | ECDHE with AES-GCM or ChaCha20-Poly1305 | Colon-separated TLS 1.2 suites. |
| protocol | String | `-all +TLSv1.2 +TLSv1.3` | Protocols for incoming and proxied TLS. |
| honor_cipher_order | String | `On` | SSLHonorCipherOrder directive. |
| compression | String | `Off` | Must remain off. |
| insecure_renegotiation | String | `Off` | Must remain off. |
| strict_sni_vhost_check | String | `Off` | SSLStrictSNIVHostCheck directive. |

## Migrating existing settings

Use `TLSv1.2`, `TLSv1.3` or the default explicit pair. The resource
rejects earlier versions and open-ended protocol expressions before writing
configuration. It applies the same policy to outbound proxy connections.

Replace OpenSSL cipher expressions with an explicit subset of the default
TLS 1.2 suites. These use ECDHE with RSA or ECDSA authentication and
AES128-GCM-SHA256, AES256-GCM-SHA384 or CHACHA20-POLY1305. TLS 1.3
suites follow OpenSSL defaults.

Use the dedicated properties for protocol, cipher and compression settings.
Additional directives must be single-line SSL directives. The resource rejects
protocol and cipher overrides, SSL engine changes, insecure renegotiation and
OpenSSL configuration commands in the directives hash. Custom templates
outside this resource must enforce their own policy.

## Examples

```ruby
apache2_mod_ssl 'default' do
  protocol 'TLSv1.3'
end
```

## Removal

`:delete`: Removes SSL configuration, the socache_shmcb module configuration and links, and the separately installed SSL package on RHEL-family, Fedora and Amazon platforms.

```ruby
apache2_mod_ssl 'default' do
  action :delete
end
```

## Additional properties

| Property | Type | Default | Description |
| --- | --- | --- | --- |
| `use_stapling` | String | `'Off'` | SSLUseStapling. |
| `stapling_responder_timeout` | String | `'5'` | SSLStaplingResponderTimeout in seconds. |
| `stapling_return_responder_errors` | String | `'Off'` | SSLStaplingReturnResponderErrors. |
| `stapling_cache` | String | `'shmcb:/var/run/ocsp(128000)'` | SSLStaplingCache. |
| `directives` | Hash | `unset` | Additional SSL directives. |
