# frozen_string_literal: true

include_controls 'apache2-default'

control 'template-render' do
  case os[:family]
  when 'debian'
    describe file('/etc/apache2/apache2.conf') do
      it { should exist }
      its('content') { should match(/Use template_cookbook property in apache2_config or apache2_install to provide your own apache2.conf/) }
    end
  when 'suse'
    describe file('/etc/apache2/httpd.conf') do
      it { should exist }
      its('content') { should match(/Use template_cookbook property in apache2_config or apache2_install to provide your own apache2.conf/) }
    end
  else
    describe file('/etc/httpd/conf/httpd.conf') do
      it { should exist }
      its('content') { should match(/Use template_cookbook property in apache2_config or apache2_install to provide your own apache2.conf/) }
    end
  end
end

control 'custom-conf' do
  case os[:family]
  when 'debian'
    describe file('/etc/apache2/conf-enabled/custom.conf') do
      it { should exist }
      its('content') { should include 'IndexIgnore . .secret *.gen' }
      its('content') { should include 'IndexOptions Charset=UTF-8' }
    end
  when 'suse'
    describe file('/etc/apache2/conf-enabled/custom.conf') do
      it { should exist }
      its('content') { should include 'IndexIgnore . .secret *.gen' }
      its('content') { should include 'IndexOptions Charset=UTF-8' }
    end
  else
    describe file('/etc/httpd/conf-enabled/custom.conf') do
      it { should exist }
      its('content') { should include 'IndexIgnore . .secret *.gen' }
      its('content') { should include 'IndexOptions Charset=UTF-8' }
    end
  end
end

control 'redirect-prefix' do
  describe http('http://localhost/legacy/index.html') do
    its('status') { should eq 307 }
    its('headers.Location') { should match %r{/current/index\.html$} }
  end
end

control 'custom-error-page' do
  describe http('http://localhost/help/not-found') do
    its('status') { should eq 404 }
    its('body') { should include 'Custom missing page' }
  end
end

if os[:family] == 'debian'
  control 'brotli-assets' do
    describe http('http://localhost/assets/style.css', headers: { 'Accept-Encoding' => 'br' }) do
      its('status') { should eq 200 }
      its('headers.Content-Encoding') { should eq 'br' }
    end
  end
end

control 'json-access-log' do
  log_dir = %w(debian suse).include?(os[:family]) ? '/var/log/apache2' : '/var/log/httpd'
  describe file("#{log_dir}/help.jsonl") do
    its('content') { should match(/\{"time":\d+,"client":"[^"]+","port":80,"status":404,"bytes":\d+,"duration_us":\d+\}/) }
  end
end
