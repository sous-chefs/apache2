# frozen_string_literal: true

describe command('apache2ctl -t') do
  its('exit_status') { should eq 0 }
end

describe command('echo | openssl s_client -connect 127.0.0.1:443 -servername app.example.org -alpn h2') do
  its('stdout') { should include 'ALPN protocol: h2' }
end

describe command('curl --noproxy "*" -ksS --http1.1 --resolve app.example.org:443:127.0.0.1 https://app.example.org/') do
  its('stdout') { should eq 'TLS site' }
end
