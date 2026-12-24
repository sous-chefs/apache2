# frozen_string_literal: true

require 'spec_helper'

describe 'apache2_redirect' do
  platform 'ubuntu'
  step_into :apache2_redirect, :apache2_conf

  context 'when redirecting a prefix' do
    recipe do
      apache2_redirect 'docs' do
        from_path '/old/'
        destination 'https://docs.example.org/new/'
        status 308
      end
    end

    it { is_expected.to render_file('/etc/apache2/conf-available/redirect-docs.conf').with_content('Redirect 308 "/old/" "https://docs.example.org/new/"') }
    it { is_expected.to create_link('/etc/apache2/conf-enabled/redirect-docs.conf') }
  end

  ['//example.org/', '/old/loop/', "https://example.org/\nInjected/", 'ftp://example.org/'].each do |invalid|
    context 'when given an unsupported target' do
      recipe do
        apache2_redirect 'unsafe' do
          from_path '/old/'
          destination invalid
        end
      end

      it { expect { chef_run }.to raise_error(ArgumentError) }
    end
  end

  context 'when deleting a redirect' do
    recipe do
      apache2_redirect 'docs' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/etc/apache2/conf-available/redirect-docs.conf') }
  end
end
