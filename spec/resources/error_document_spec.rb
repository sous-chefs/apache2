# frozen_string_literal: true

require 'spec_helper'

describe 'apache2_error_document' do
  platform 'ubuntu'
  step_into :apache2_error_document, :apache2_conf

  context 'when configuring local responses' do
    recipe do
      apache2_error_document 'orders' do
        location '/orders/'
        documents 503 => '/offline.html', 404 => '/missing.html'
      end
    end

    it 'scopes sorted directives to one path' do
      is_expected.to render_file('/etc/apache2/conf-available/errors-orders.conf').with_content(<<~CONFIG)
        <Location "/orders/">
          ErrorDocument 404 "/missing.html"
          ErrorDocument 503 "/offline.html"
        </Location>
      CONFIG
    end
  end

  [{ 404 => 'https://example.org/' }, { 200 => '/ok' }, { 404 => "/missing\nInjected" }].each do |invalid|
    context 'with invalid error documents' do
      recipe do
        apache2_error_document 'bad' do
          documents invalid
        end
      end

      it { expect { chef_run }.to raise_error(ArgumentError, /HTTP error/) }
    end
  end

  context 'when deleting a mapping' do
    recipe do
      apache2_error_document 'orders' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/etc/apache2/conf-available/errors-orders.conf') }
  end
end
