# frozen_string_literal: true

require 'spec_helper'

describe 'PHP-FPM TCP routing' do
  step_into :apache2_php_fpm_site
  platform 'ubuntu'

  before do
    allow_any_instance_of(Chef::Provider).to receive(:shell_out!).with('/usr/sbin/apache2ctl', '-t')
  end

  context 'PHP-FPM on TCP' do
    recipe do
      apache2_php_fpm_site 'shop' do
        server_name 'shop.example.org'
        document_root '/srv/shop'
        tcp_host '127.0.0.1'
        tcp_port 9010
      end
    end

    it { is_expected.to render_file('/etc/apache2/sites-enabled/php_fpm-shop.conf').with_content('SetHandler "proxy:fcgi://127.0.0.1:9010"') }
  end

  context 'ambiguous PHP-FPM backend' do
    recipe do
      apache2_php_fpm_site 'shop' do
        server_name 'shop.example.org'
        document_root '/srv/shop'
        socket '/run/shop.sock'
        tcp_host '127.0.0.1'
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /socket or tcp_host/) }
  end

  context 'default TCP port' do
    recipe do
      apache2_php_fpm_site 'shop' do
        server_name 'shop.example.org'
        document_root '/srv/shop'
        tcp_host 'localhost'
      end
    end

    it { is_expected.to render_file('/etc/apache2/sites-enabled/php_fpm-shop.conf').with_content('SetHandler "proxy:fcgi://localhost:9000"') }
  end
end
