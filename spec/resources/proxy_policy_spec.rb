# frozen_string_literal: true

require 'spec_helper'

describe 'forward proxy policy' do
  step_into :apache2_mod_proxy, :apache2_module
  platform 'ubuntu'

  context 'a normal reverse proxy' do
    recipe do
      apache2_mod_proxy 'default' do
        require 'all granted'
      end
    end

    it { is_expected.to render_file('/etc/apache2/mods-available/proxy.conf').with_content('ProxyRequests Off') }
  end

  context 'without acknowledgement' do
    recipe do
      apache2_mod_proxy 'default' do
        proxy_requests 'on'
        require 'local'
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /allow_forward_proxy/) }
  end

  ['all granted', 'All   Granted', 'ip 0.0.0.0/0', 'ip ::/0', 'ip 0.0.0.0/1 128.0.0.0/1', 'ip 999.0.0.1', 'ip'].each do |rule|
    context "with unrestricted or malformed Require #{rule}" do
      recipe do
        apache2_mod_proxy 'default' do
          proxy_requests 'On'
          allow_forward_proxy true
          require rule
        end
      end

      it { expect { chef_run }.to raise_error(ArgumentError) }
    end
  end

  context 'a restricted forward proxy' do
    recipe do
      apache2_module 'proxy' do
        mod_conf proxy_requests: 'On', allow_forward_proxy: true, require: 'ip 192.0.2.0/24 ::1'
      end
    end

    it 'enables only the declared clients' do
      is_expected.to render_file('/etc/apache2/mods-available/proxy.conf')
        .with_content('ProxyRequests On')
        .with_content('Require ip 192.0.2.0/24 ::1')
    end
  end
end
