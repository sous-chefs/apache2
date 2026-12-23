# frozen_string_literal: true

require 'spec_helper'

describe 'proxy virtual hosts' do
  step_into :apache2_reverse_proxy_site, :apache2_php_fpm_site
  platform 'ubuntu'

  before do
    allow_any_instance_of(Chef::Provider).to receive(:shell_out!).with('/usr/sbin/apache2ctl', '-t')
  end

  context 'reverse proxy' do
    recipe do
      apache2_reverse_proxy_site 'api.conf' do
        server_name 'api.example.org'
        backend 'http://127.0.0.1:8080/api'
        preserve_host true
      end
    end

    let(:site) { '/etc/apache2/sites-enabled/reverse_proxy-api.conf' }
    it { is_expected.to render_file(site).with_content('ProxyRequests Off') }
    it { is_expected.not_to render_file(site).with_content('SSLProxyEngine') }
    it { is_expected.not_to render_file(site).with_content('ProxyTimeout') }
    it { is_expected.to render_file(site).with_content('ProxyPreserveHost On') }
    it { is_expected.to render_file(site).with_content('ProxyPass "/" "http://127.0.0.1:8080/api/"') }
    it { is_expected.to render_file(site).with_content('ProxyPassReverse "/" "http://127.0.0.1:8080/api/"') }
  end

  context 'verified HTTPS backend' do
    recipe do
      apache2_reverse_proxy_site 'secure' do
        server_name 'secure.example.org'
        backend 'https://upstream.example.org:8443/api/'
        backend_ca_file '/etc/ssl/ca.pem'
        proxy_timeout 25
      end
    end

    let(:site) { '/etc/apache2/sites-enabled/reverse_proxy-secure.conf' }
    it { is_expected.to render_file(site).with_content('SSLProxyVerify require') }
    it { is_expected.to render_file(site).with_content('SSLProxyCheckPeerName On') }
    it { is_expected.to render_file(site).with_content('SSLProxyCheckPeerExpire On') }
    it { is_expected.to render_file(site).with_content('SSLProxyCACertificateFile "/etc/ssl/ca.pem"') }
    it { is_expected.to render_file(site).with_content('ProxyTimeout 25') }
    it { is_expected.to render_file(site).with_content('ProxyPass "/" "https://upstream.example.org:8443/api/"') }
  end

  context 'HTTPS without a CA file' do
    recipe do
      apache2_reverse_proxy_site 'api' do
        server_name 'api.example.org'
        backend 'https://upstream.example.org/'
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /require backend_ca_file/) }
  end

  context 'invalid timeout' do
    recipe do
      apache2_reverse_proxy_site 'api' do
        server_name 'api.example.org'
        backend 'http://localhost:8080'
        proxy_timeout 0
      end
    end

    it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /positive/) }
  end

  context 'PHP-FPM socket' do
    recipe do
      apache2_php_fpm_site 'shop' do
        server_name 'shop.example.org'
        document_root '/srv/shop'
        socket '/run/php/shop.sock'
        port 8080
      end
    end

    let(:site) { '/etc/apache2/sites-enabled/php_fpm-shop.conf' }
    it { is_expected.to render_file(site).with_content('<VirtualHost *:8080>') }
    it { is_expected.to render_file(site).with_content('DocumentRoot "/srv/shop"') }
    it { is_expected.to render_file(site).with_content('SetHandler "proxy:unix:/run/php/shop.sock|fcgi://localhost/"') }
  end

  context 'invalid backend port' do
    recipe do
      apache2_reverse_proxy_site 'api' do
        server_name 'api.example.org'
        backend 'http://localhost:65536'
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /Backend port/) }
  end

  context 'filesystem root' do
    recipe do
      apache2_php_fpm_site 'shop' do
        server_name 'shop.example.org'
        document_root '/srv/..'
        socket '/run/php/shop.sock'
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /dedicated document root/) }
  end

  context 'removal' do
    recipe do
      apache2_php_fpm_site 'shop' do
        action :delete
      end

      apache2_reverse_proxy_site 'api' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/etc/apache2/sites-enabled/php_fpm-shop.conf') }
    it { is_expected.to delete_file('/etc/apache2/sites-enabled/reverse_proxy-api.conf') }
  end
end
