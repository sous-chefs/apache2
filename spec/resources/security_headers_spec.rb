# frozen_string_literal: true

require 'spec_helper'

describe 'apache2_security_headers' do
  platform 'ubuntu'
  step_into :apache2_security_headers, :apache2_conf

  context 'with scoped headers and CSP' do
    recipe do
      apache2_security_headers 'portal' do
        location '/portal'
        content_security_policy 'default-src' => ["'self'"], 'img-src' => ["'self'", 'https://cdn.example.org'], 'upgrade-insecure-requests' => []
      end
    end

    it { is_expected.to enable_apache2_module('headers') }

    it 'sets each header once across both response tables' do
      is_expected.to render_file('/etc/apache2/conf-available/headers-portal.conf')
        .with_content(%r{<Location "/portal">})
        .with_content(/Header onsuccess unset X-Content-Type-Options/)
        .with_content(/Header always set X-Content-Type-Options "nosniff"/)
        .with_content(%r{Header always set Content-Security-Policy "default-src 'self'; img-src 'self' https://cdn.example.org; upgrade-insecure-requests"})
    end
  end

  context 'with report-only CSP' do
    recipe do
      apache2_security_headers 'portal' do
        location '/'
        headers({})
        content_security_policy 'default-src' => ["'none'"]
        report_only true
      end
    end

    it 'does not emit enforcing CSP or default headers' do
      is_expected.to render_file('/etc/apache2/conf-available/headers-portal.conf').with_content(/Header always set Content-Security-Policy-Report-Only /)
      is_expected.not_to render_file('/etc/apache2/conf-available/headers-portal.conf').with_content(/Header always set Content-Security-Policy /)
      is_expected.not_to render_file('/etc/apache2/conf-available/headers-portal.conf').with_content(/X-Content-Type-Options/)
    end
  end

  context 'deletion' do
    recipe do
      apache2_security_headers 'portal' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/etc/apache2/conf-available/headers-portal.conf') }
    it { is_expected.not_to disable_apache2_module('headers') }
  end

  context 'invalid header' do
    recipe do
      apache2_security_headers 'portal' do
        location '/'
        headers 'X-Frame-Options' => "DENY\nHeader unset X-Test"
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /Invalid header/) }
  end

  context 'invalid CSP source' do
    recipe do
      apache2_security_headers 'portal' do
        location '/'
        content_security_policy 'default-src' => ["'self'; script-src *"]
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /Invalid source/) }
  end
end
