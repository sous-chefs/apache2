# apache2_json_log

Write one JSON object per request to a separate file across virtual hosts.
This uses `GlobalLog` from Apache 2.4.19 or later and preserves existing
virtual host access logs.

```ruby
apache2_json_log 'orders' do
  location '/orders/'
  log_file '/var/log/apache2/orders.jsonl'
  notifies :reload, 'apache2_service[default]', :delayed
end
```

The URL prefix defaults to `/` and must end in a slash. The file defaults to
`NAME.jsonl` in the platform log directory. Use a unique alphanumeric name
with optional underscores and hyphens. Choose a trusted, existing log
directory, restrict access to the client addresses and arrange log rotation.

Each record contains Unix time in seconds, client IP address, port, final
status, response bytes and request duration in microseconds. The format
omits raw request targets and headers to avoid logging arbitrary strings
with Apache's non-JSON escaping.

```json
{"time":1767225600,"client":"192.0.2.1","port":80,"status":200,"bytes":120,"duration_us":512}
```

The default `:enable` action writes and links `json-log-NAME.conf`.
Use `:disable` to unlink it or `:delete` to also remove the snippet.
Existing logs remain on disk.
