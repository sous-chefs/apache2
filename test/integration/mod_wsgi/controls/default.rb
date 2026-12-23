# frozen_string_literal: true

include_controls 'apache2-default' do
  skip_control 'welcome-page'
end

httpd_command =
  case os.family
  when 'fedora', 'amazon', 'suse'
    'httpd -M'
  when 'redhat'
    os.release.to_i >= 9 ? 'httpd -M' : 'apachectl -M'
  else
    'apachectl -M'
  end

control 'WSGI module enabled & running' do
  impact 1
  desc 'wsgi module should be enabled with config'

  describe command httpd_command do
    its('stdout') { should match(/wsgi_module/) }
  end

  describe http('localhost') do
    its('status') { should eq 200 }
    its('body') { should match /Hello World!/ }
  end
end

control 'preserve-local-configuration' do
  base = %w(debian suse).include?(os.family) ? '/etc/apache2' : '/etc/httpd'
  describe file("#{base}/conf.modules.d/local-site.conf") do
    its('content') { should include 'Preserve local configuration' }
  end
end

control 'wsgi-daemon-groups' do
  %w(shop news).each do |app|
    describe http('http://localhost/', headers: { 'Host' => "#{app}.example.test" }) do
      its('status') { should eq 200 }
      its('body') { should eq "Hello World! #{app}" }
    end
  end
end
