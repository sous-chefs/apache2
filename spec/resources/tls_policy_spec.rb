# frozen_string_literal: true

require 'spec_helper'

describe 'Apache TLS policy' do
  step_into :apache2_mod_ssl
  platform 'debian', '12'
  before { stub_command('/usr/sbin/apache2ctl -t').and_return('OK') }

  context 'defaults' do
    recipe { apache2_mod_ssl 'secure' }

    %w(SSLProtocol SSLProxyProtocol).each do |directive|
      it { is_expected.to render_file('/etc/apache2/mods-available/ssl.conf').with_content("#{directive} -all +TLSv1.2 +TLSv1.3") }
    end
    it { is_expected.to render_file('/etc/apache2/mods-available/ssl.conf').with_content('ECDHE-ECDSA-AES128-GCM-SHA256') }
  end

  context 'TLS 1.3 only' do
    recipe do
      apache2_mod_ssl 'strict' do
        protocol 'TLSv1.3'
        directives 'SSLSessionTickets' => 'Off'
      end
    end

    it { is_expected.to render_file('/etc/apache2/mods-available/ssl.conf').with_content('SSLProtocol -all +TLSv1.3') }
    it { is_expected.to render_file('/etc/apache2/mods-available/ssl.conf').with_content('SSLSessionTickets Off') }
  end

  [
    [:protocol, 'TLSv1.1'], [:protocol, 'all'], [:protocol, '-all +TLSv1 +TLSv1.2'],
    [:protocol, "TLSv1.2\nSSLProtocol all"], [:compression, 'On'], [:insecure_renegotiation, 'On'],
    [:directives, { 'sslprotocol' => 'all' }], [:directives, { 'SSLProxyProtocol' => 'TLSv1' }],
    [:directives, { 'SSLOpenSSLConfCmd' => 'MinProtocol TLSv1' }],
    [:directives, { 'SSLSessionTickets' => "Off\nSSLProtocol all" }],
    [:cipher_suite, 'ALL:@SECLEVEL=0'], [:session_cache_timeout, "10\nSSLProtocol all"]
  ].each do |key, value|
    context "unsafe #{key} #{value.inspect}" do
      recipe do
        apache2_mod_ssl 'legacy' do
          public_send(key, value)
        end
      end

      it 'rejects the setting before writing' do
        expect { chef_run }.to raise_error(ArgumentError, /TLS/)
      end
    end
  end
end
