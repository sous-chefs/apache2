# frozen_string_literal: true

require 'spec_helper'

describe 'apache2_json_log' do
  platform 'ubuntu'
  step_into :apache2_json_log, :apache2_conf

  context 'when logging a path' do
    recipe do
      apache2_json_log 'orders' do
        location '/orders/'
      end
    end

    it 'writes a global log matching the prefix without raw request data' do
      is_expected.to render_file('/etc/apache2/conf-available/json-log-orders.conf').with_content(<<~'CONFIG')
        GlobalLog "/var/log/apache2/orders.jsonl" "{\"time\":%{sec}t,\"client\":\"%a\",\"port\":%p,\"status\":%>s,\"bytes\":%B,\"duration_us\":%D}" "expr=%{REQUEST_URI} -strmatch '/orders/*'"
      CONFIG
    end
  end

  context 'when a pipe is supplied' do
    recipe do
      apache2_json_log 'orders' do
        log_file '|some-command'
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /absolute JSON log/) }
  end

  context 'when deleting the configuration' do
    recipe do
      apache2_json_log 'orders' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/etc/apache2/conf-available/json-log-orders.conf') }
    it { is_expected.not_to delete_file('/var/log/apache2/orders.jsonl') }
  end
end
