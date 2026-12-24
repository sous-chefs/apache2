# frozen_string_literal: true

require 'spec_helper'

describe 'Apache balancer health checks' do
  step_into :apache2_mod_proxy_balancer
  platform 'ubuntu'

  let(:pool) { '/etc/apache2/mods-available/proxy_balancer.conf' }

  context 'health checks for worker groups' do
    recipe do
      apache2_mod_proxy_balancer 'default' do
        balancer_name 'workers'
        members %w(http://127.0.0.1:8001 http://127.0.0.1:8002)
        health_check_path '/ready'
        health_check_interval 7
        health_check_failures 3
      end
    end

    it { is_expected.to render_file(pool).with_content('<Proxy "balancer://workers">') }
    it { is_expected.to render_file(pool).with_content('BalancerMember "http://127.0.0.1:8001" hcmethod=GET hcuri=/ready hcinterval=7 hcfails=3 hcpasses=1') }
    it { is_expected.to render_file(pool).with_content('BalancerMember "http://127.0.0.1:8002"') }
    it { is_expected.to render_file(pool).with_content('Require local') }
  end

  context 'missing members' do
    recipe do
      apache2_mod_proxy_balancer 'default' do
        health_check_path '/ready'
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /require members/) }
  end

  context 'invalid member' do
    recipe do
      apache2_mod_proxy_balancer 'default' do
        members %w(http://127.0.0.1:65536)
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /HTTP member/) }
  end
end
