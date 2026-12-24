# frozen_string_literal: true

require 'spec_helper'

describe 'Apache proxy routing' do
  step_into :apache2_reverse_proxy_site
  platform 'ubuntu'

  before do
    allow_any_instance_of(Chef::Provider).to receive(:shell_out!).with('/usr/sbin/apache2ctl', '-t')
  end

  let(:site) { '/etc/apache2/sites-enabled/reverse_proxy-app.conf' }

  context 'specific routes alongside a default backend' do
    recipe do
      apache2_reverse_proxy_site 'app' do
        server_name 'app.example.org'
        backend 'balancer://workers'
        paths '/api/' => 'http://api.local:8080', '/api/live/' => 'wss://events.local/socket'
        backend_ca_file '/etc/ssl/ca.pem'
      end
    end

    it 'puts the longest path before the shorter and catch-all routes' do
      expect(chef_run).to render_file(site).with_content(%r{ProxyPass "/api/live/" "wss://events.local/socket/".*ProxyPass "/api/" "http://api.local:8080/".*ProxyPass "/" "balancer://workers/"}m)
    end

    it { is_expected.to render_file(site).with_content('ProxyPassReverse "/api/" "http://api.local:8080/"') }
    it { is_expected.to render_file(site).with_content('SSLProxyVerify require') }
  end

  context 'unencrypted WebSocket' do
    recipe do
      apache2_reverse_proxy_site 'app' do
        server_name 'app.example.org'
        backend 'ws://events.local:9090'
      end
    end

    it { is_expected.to render_file(site).with_content('ProxyPass "/" "ws://events.local:9090/"') }
  end

  {
    '/api/' => 'wss://events.local',
    '/oops/' => 'http://app.local:65536',
    '/bad path/' => 'http://app.local',
    '/x/' => 'http://app.local/../../private',
    '/' => 'http://app.local',
  }.each do |path, destination|
    context "invalid routing for #{path}" do
      recipe do
        apache2_reverse_proxy_site 'app' do
          server_name 'app.example.org'
          backend 'http://app.local'
          paths path => destination
        end
      end

      it { expect { chef_run }.to raise_error(ArgumentError) }
    end
  end
end
