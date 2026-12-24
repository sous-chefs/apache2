# frozen_string_literal: true

require 'spec_helper'

describe 'apache2_install' do
  step_into :apache2_module, :apache2_install, :apache2_conf, :apache2_mod
  platform 'ubuntu'

  context 'install an apache2_module with default properties' do
    recipe do
      apache2_install 'default'

      service 'apache2' do
        service_name lazy { apache_platform_service_name }
        supports restart: true, status: true, reload: true
        action :nothing
      end

      apache2_module 'sed'
    end

    it 'Creates a LoadModule file with the correct path' do
      stub_command('/usr/sbin/apache2ctl -t').and_return('foo')

      is_expected.to run_execute('a2enmod sed')
    end

    it 'Creates the security template' do
      stub_command('/usr/sbin/apache2ctl -t').and_return('foo')
      is_expected.to render_file('/etc/apache2/conf-available/security.conf')
        .with_content(/ServerTokens Prod/)
        .with_content(/ServerSignature Off/)
        .with_content(/TraceEnable Off/)
    end

    it 'Creates the ports template' do
      stub_command('/usr/sbin/apache2ctl -t').and_return('foo')
      is_expected.to render_file('/etc/apache2/ports.conf')
        .with_content(/Listen 80/)
        .with_content(/Listen 443/)
    end

    it 'Creates the charset template' do
      stub_command('/usr/sbin/apache2ctl -t').and_return('foo')
      is_expected.to render_file('/etc/apache2/conf-available/charset.conf')

      is_expected.not_to render_file('/etc/apache2/conf-available/charset.conf')
        .with_content(/AddDefaultCharset /)
    end
  end
end

describe 'apache2_conf' do
  step_into :apache2_conf
  platform 'ubuntu'

  context 'explicit extension and custom path' do
    recipe do
      apache2_conf 'security.conf' do
        path '/etc/local'
      end
    end

    it { is_expected.to create_template('/etc/local/security.conf') }
    it { is_expected.to create_link('/etc/apache2/conf-enabled/security.conf').with(to: '/etc/local/security.conf') }
  end

  [:disable, :delete].each do |operation|
    context operation.to_s do
      recipe do
        apache2_conf 'security.conf' do
          action operation
        end
      end

      before do
        allow(::File).to receive(:symlink?).and_call_original
        allow(::File).to receive(:symlink?).with('/etc/apache2/conf-enabled/security.conf').and_return(true)
      end

      it 'preserves regular files at the enabled path' do
        allow(::File).to receive(:symlink?).with('/etc/apache2/conf-enabled/security.conf').and_return(false)
        is_expected.not_to delete_link('/etc/apache2/conf-enabled/security.conf')
      end

      it { is_expected.to delete_link('/etc/apache2/conf-enabled/security.conf') }
      if operation == :delete
        it { is_expected.to delete_file('/etc/apache2/conf-available/security.conf') }
      else
        it { is_expected.not_to delete_file('/etc/apache2/conf-available/security.conf') }
      end
    end
  end
end

describe 'apache2_conf with a custom template' do
  step_into :apache2_conf
  platform 'ubuntu'

  recipe do
    apache2_conf 'frontend' do
      source 'security.conf.erb'
    end
  end

  it { is_expected.to render_file('/etc/apache2/conf-available/frontend.conf').with_content(/ServerTokens Prod/) }
  it { is_expected.to create_link('/etc/apache2/conf-enabled/frontend.conf').with(to: '/etc/apache2/conf-available/frontend.conf') }
end
