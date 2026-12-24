# frozen_string_literal: true

require 'spec_helper'

describe 'guarded Apache modules' do
  step_into :apache2_install, :apache2_module
  platform 'ubuntu'

  %w(info dumpio example proxy_connect).each do |mod|
    context "enabling #{mod} directly" do
      recipe do
        apache2_module mod
      end

      it { expect { chef_run }.to raise_error(ArgumentError, /acknowledge_risk true/) }
    end
  end

  context 'using a custom name' do
    recipe do
      apache2_module 'diagnostics' do
        path '/opt/apache/mod_info.so'
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /mod_info/) }
  end

  context 'an external module path' do
    recipe do
      apache2_module 'vendor' do
        path '/opt/vendor/mod_vendor.so'
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /outside.*acknowledge_risk/) }
  end

  context 'an acknowledged external module' do
    recipe do
      apache2_module 'vendor' do
        path '/opt/vendor/mod_vendor.so'
        acknowledge_risk true
      end
    end

    it { is_expected.to create_file('/etc/apache2/mods-available/vendor.load').with_content("LoadModule vendor_module /opt/vendor/mod_vendor.so\n") }
  end

  context 'third-party modules installed in the distribution module directory' do
    recipe do
      apache2_module 'wsgi' do
        mod_name 'mod_wsgi.so'
      end

      apache2_module 'auth_cas' do
        conf false
      end
    end

    it { is_expected.to create_file('/etc/apache2/mods-available/wsgi.load') }
    it { is_expected.to create_file('/etc/apache2/mods-available/auth_cas.load') }
  end

  context 'explicit acceptance' do
    recipe do
      apache2_module 'info' do
        acknowledge_risk true
      end
    end

    it { is_expected.to create_file('/etc/apache2/mods-available/info.load') }
  end

  context 'disabling a guarded module' do
    recipe do
      apache2_module 'info' do
        action :disable
      end
    end

    it { expect { chef_run }.not_to raise_error }
  end

  context 'an incomplete installation acknowledgement' do
    recipe do
      apache2_install 'default' do
        modules %w(info dumpio)
        acknowledged_modules %w(info)
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /dumpio.*acknowledged_modules/) }
  end

  context 'an acknowledged installation' do
    recipe do
      apache2_install 'default' do
        modules %w(info proxy proxy_http)
        acknowledged_modules %w(info)
      end
    end

    before { stub_command('/usr/sbin/apache2ctl -t').and_return(true) }

    it { is_expected.to create_file('/etc/apache2/mods-available/info.load') }
    it { is_expected.to create_file('/etc/apache2/mods-available/proxy_http.load') }
  end
end
