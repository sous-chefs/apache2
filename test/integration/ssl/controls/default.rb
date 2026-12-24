# frozen_string_literal: true

include_controls 'apache2-default' do
  skip_control 'welcome-page'
end

control 'hello-world' do
  impact 1
  desc 'Hello World page should be visible'

  describe http('https://127.0.0.1', ssl_verify: false) do
    its('status') { should eq 200 }
    its('body') { should cmp /Hello World/ }
  end
end

control 'tls-versions' do
  describe command('openssl s_client -connect 127.0.0.1:443 -tls1_2 -brief </dev/null 2>&1') do
    its('exit_status') { should eq 0 }
    its('stdout') { should match(/Protocol version: TLSv1\.2/) }
  end

  describe command('openssl s_client -connect 127.0.0.1:443 -tls1_3 -brief </dev/null 2>&1') do
    its('exit_status') { should eq 0 }
    its('stdout') { should match(/Protocol version: TLSv1\.3/) }
  end
end
