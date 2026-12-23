# frozen_string_literal: true

include_controls 'apache2-default' do
  skip_control 'welcome-page'
end

control 'hello-world' do
  impact 1
  desc 'Hello World page should be visible'

  describe http('localhost') do
    its('status') { should eq 200 }
    its('body') { should cmp /Hello World/ }
  end
end

control 'reverse-proxy-site' do
  describe http('http://localhost/', headers: { 'Host' => 'frontend.example.test' }) do
    its('status') { should eq 200 }
    its('body') { should match /Hello World/ }
    its('headers.Via') { should match /1\.[01]/ }
  end
end

control 'disabled-site' do
  impact 1
  desc 'Site config should be installed, but disabled'

  apache_dir = case os[:family]
               when 'debian', 'suse'
                 '/etc/apache2'
               else
                 '/etc/httpd'
               end

  describe file("#{apache_dir}/sites-available/disabled_site.conf") do
    it { should exist }
  end

  describe file("#{apache_dir}/sites-enabled/disabled_site.conf") do
    it { should_not exist }
  end
end

control 'configuration-link' do
  base = %w(debian suse).include?(os.family) ? '/etc/apache2' : '/etc/httpd'
  describe file("#{base}/conf-enabled/local-example.conf") do
    its('link_path') { should eq "#{base}/conf-available/local-example.conf" }
    its('content') { should include 'Managed by apache2_conf' }
  end
end
