# frozen_string_literal: true

require 'spec_helper'

describe 'apache2_tls_site' do
  platform 'debian', '12'
  step_into :apache2_tls_site

  context 'with HTTP/2' do
    recipe do
      apache2_tls_site 'app' do
        server_name 'app.example.org'
        document_root '/srv/app'
        certificate_file '/etc/ssl/app.pem'
        key_file '/etc/ssl/app.key'
        http2 true
      end
    end

    it 'writes the site with a certificate and HTTP/1.1 fallback' do
      expect(chef_run).to render_file('/etc/apache2/sites-enabled/tls-app.conf').with_content('Protocols h2 http/1.1')
      expect(chef_run).to render_file('/etc/apache2/sites-enabled/tls-app.conf').with_content('SSLCertificateFile "/etc/ssl/app.pem"')
    end
  end

  context 'deletion' do
    recipe { apache2_tls_site('app') { action :delete } }

    it 'needs only a site name' do
      expect(chef_run).to delete_file('/etc/apache2/sites-enabled/tls-app.conf')
    end
  end
end
