# frozen_string_literal: true

require 'spec_helper'

describe 'apache2_mod_wsgi' do
  step_into :apache2_install, :apache2_mod_wsgi, :apache2_module

  platform 'ubuntu'

  context 'Setup and enable WSGI module' do
    recipe do
      service 'apache2' do
        service_name lazy { apache_platform_service_name }
        supports restart: true, status: true, reload: true
        action :nothing
      end

      apache2_install 'wsgitest'

      apache2_mod_wsgi 'wsgitest'
    end

    before do
      stub_command('/usr/sbin/apache2ctl -t').and_return('foo')
    end

    it do
      is_expected.to install_package('libapache2-mod-wsgi-py3')
    end

    it do
      is_expected.to enable_apache2_module('wsgi').with(
        identifier: 'wsgi_module',
        mod_name: 'mod_wsgi.so'
      )
    end
  end

  context 'Enable WSGI module with custom properties' do
    recipe do
      apache2_install 'wsgicustom'

      service 'apache2' do
        service_name lazy { apache_platform_service_name }
        supports restart: true, status: true, reload: true
        action :nothing
      end

      apache2_mod_wsgi 'wsgicustom' do
        module_name 'wsgitest_module'
        so_filename 'libwsgitest.so'
        package_name 'mod_wsgitest'
      end
    end

    before do
      stub_command('/usr/sbin/apache2ctl -t').and_return('foo')
    end

    it do
      is_expected.to install_package('mod_wsgitest')
    end

    it do
      is_expected.to enable_apache2_module('wsgi').with(
        identifier: 'wsgitest_module',
        mod_name: 'libwsgitest.so'
      )
    end
  end

  context 'Do not install module package' do
    recipe do
      apache2_install 'wsgicustom'

      service 'apache2' do
        service_name lazy { apache_platform_service_name }
        supports restart: true, status: true, reload: true
        action :nothing
      end

      apache2_mod_wsgi 'wsgicustom' do
        package_name 'mod_wsgitest'
        install_package false
      end
    end

    before do
      stub_command('/usr/sbin/apache2ctl -t').and_return('foo')
    end

    it do
      is_expected.to_not install_package('mod_wsgitest')
    end
  end

  context 'Amazon Linux with an explicit source build' do
    platform 'amazon', '2023'

    recipe do
      apache2_mod_wsgi 'wsgi' do
        install_method 'source'
      end
    end

    it { is_expected.to render_file('/etc/httpd/conf-enabled/wsgi-sockets.conf').with_content('WSGISocketPrefix /var/run/httpd/wsgi') }
    it { is_expected.to run_execute('compile mod_wsgi').with(creates: '/usr/lib64/httpd/modules/mod_wsgi.so') }
    it { is_expected.to enable_apache2_module('wsgi').with(mod_name: 'mod_wsgi.so') }
    it { is_expected.not_to install_package('python3-mod_wsgi') }

    it 'records ownership only when compilation succeeds' do
      marker = '/usr/lib64/httpd/modules/mod_wsgi.so.apache2-source'
      expect(chef_run.file(marker).action).to eq [:nothing]
      expect(chef_run.execute('compile mod_wsgi')).to notify("file[#{marker}]").to(:create).immediately
    end
  end

  context 'unsupported source deletion' do
    recipe do
      apache2_mod_wsgi 'wsgi' do
        install_method 'source'
        action :delete
      end
    end

    it 'fails before disabling the module' do
      expect_any_instance_of(Chef::Provider).not_to receive(:apache2_module)
      expect { chef_run }.to raise_error(ArgumentError, /Amazon Linux only/)
    end
  end
end
