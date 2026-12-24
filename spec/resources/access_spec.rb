# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/policy'

describe 'apache2_access' do
  step_into :apache2_htpasswd, :apache2_access, :apache2_conf
  platform 'ubuntu'

  context 'with an IP allow list and a password file' do
    recipe do
      apache2_htpasswd 'staff' do
        users 'demo' => '$2y$10$Ge1zLXlAm28LA8JO7ENnaeisxMjrqDSG9hyk7OlulqOPGd2ZWEJCu'
      end

      apache2_access 'staff' do
        location '/admin'
        htpasswd 'staff'
        allow %w(192.0.2.0/24 ::1)
      end
    end

    it 'restricts password file access and suppresses backup and log output' do
      is_expected.to create_file('/etc/apache2-passwords/.htpasswd-staff').with(owner: 'root', group: 'www-data', mode: '0640', sensitive: true, backup: false)
    end

    it 'requires both an allowed address and a valid user' do
      is_expected.to render_file('/etc/apache2/conf-available/access-staff.conf')
        .with_content(%r{<Location "/admin">})
        .with_content(%r{AuthUserFile "/etc/apache2-passwords/\.htpasswd-staff"})
        .with_content(%r{<RequireAll>\s+Require ip 192.0.2.0/24 ::1\s+Require valid-user\s+</RequireAll>})
    end
  end

  context 'deleting an access policy' do
    recipe do
      apache2_access 'staff' do
        action :delete
      end

      apache2_htpasswd 'staff' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/etc/apache2/conf-available/access-staff.conf') }
    it { is_expected.to delete_file('/etc/apache2-passwords/.htpasswd-staff') }
  end

  context 'without a restriction' do
    recipe do
      apache2_access 'empty' do
        location '/'
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /Set allow/) }
  end
end

describe Apache2::Cookbook::Policy do
  it 'rejects invalid users, cleartext passwords and invalid identifiers' do
    expect { described_class.password_file({}) }.to raise_error(ArgumentError)
    expect { described_class.password_file('demo' => 'plaintext') }.to raise_error(ArgumentError)
    expect { described_class.identifier('user:another') }.to raise_error(ArgumentError)
    expect { described_class.identifier('../other') }.to raise_error(ArgumentError)
  end

  it 'requires literal locations and valid addresses' do
    expect { described_class.location("/admin\nRequire all granted") }.to raise_error(ArgumentError)
    expect { described_class.location('/../') }.to raise_error(ArgumentError)
    expect { described_class.networks(['::1/129']) }.to raise_error(ArgumentError)
    expect { described_class.networks(['192.168.0.999']) }.to raise_error(ArgumentError)
  end
end
