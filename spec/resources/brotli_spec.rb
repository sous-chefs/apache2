# frozen_string_literal: true

require 'spec_helper'

describe 'apache2_brotli' do
  platform 'ubuntu'
  step_into :apache2_brotli, :apache2_conf

  context 'with a static path' do
    recipe do
      apache2_brotli 'assets' do
        location '/assets/'
        mime_types %w(text/css text/css text/javascript)
      end
    end

    it { is_expected.to enable_apache2_module('filter').with(conf: false) }
    it { is_expected.to enable_apache2_module('brotli').with(conf: false) }
    it 'scopes compression to selected content' do
      is_expected.to render_file('/etc/apache2/conf-available/brotli-assets.conf').with_content(<<~CONFIG)
        <Location "/assets/">
          AddOutputFilterByType BROTLI_COMPRESS text/css text/javascript
        </Location>
      CONFIG
    end
  end

  context 'with malformed content types' do
    recipe do
      apache2_brotli 'assets' do
        location '/assets/'
        mime_types ["text/css\nInjected"]
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /MIME types/) }
  end

  context 'when deleting a filter' do
    recipe do
      apache2_brotli 'assets' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/etc/apache2/conf-available/brotli-assets.conf') }
    it { is_expected.not_to disable_apache2_module('brotli') }
  end
end
