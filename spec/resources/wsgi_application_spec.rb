# frozen_string_literal: true

require 'spec_helper'

describe 'apache2_wsgi_application' do
  step_into :apache2_wsgi_application
  platform 'ubuntu'

  context 'application with virtualenv' do
    before do
      allow_any_instance_of(Chef::Provider).to receive(:shell_out!).with('/usr/sbin/apache2ctl', '-t')
    end

    recipe do
      apache2_wsgi_application 'shop' do
        server_name 'shop.example.org'
        script '/srv/shop/site.wsgi'
        python_home '/srv/shop/env'
        processes 2
        threads 8
      end
    end

    let(:path) { '/etc/apache2/sites-enabled/wsgi-shop.conf' }
    it { is_expected.to render_file(path).with_content('WSGIDaemonProcess shop processes=2 threads=8 python-home=/srv/shop/env') }
    it { is_expected.to render_file(path).with_content('WSGIScriptAlias / "/srv/shop/site.wsgi"') }
    it 'fails the converge even when the template is unchanged and Apache rejects it' do
      expect_any_instance_of(Chef::Provider).to receive(:shell_out!).with('/usr/sbin/apache2ctl', '-t').and_raise('invalid configuration')
      expect { chef_run }.to raise_error(RuntimeError, /invalid configuration/)
    end
  end

  context 'removal' do
    recipe do
      apache2_wsgi_application 'shop' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/etc/apache2/sites-enabled/wsgi-shop.conf') }
  end
end
