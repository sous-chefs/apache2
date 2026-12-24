# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/site_validation'

describe Apache2::Cookbook::SiteValidation do
  it 'isolates the candidate and preserves the current site on failure' do
    Dir.mktmpdir do |dir|
      main = File.join(dir, 'httpd')
      target = File.join(dir, 'app.conf')
      candidate = File.join(dir, 'staged')
      other = File.join(dir, 'other.conf')
      File.write(main, "IncludeOptional sites-enabled/*.conf\n")
      File.write(target, 'working')
      File.write(other, 'existing')
      File.write(candidate, 'invalid')
      allow(Mixlib::ShellOut).to receive(:new) do |binary, flag, option, path|
        expect([binary, flag, option]).to eq %w(/usr/sbin/httpd -t -f)
        expect(File.read(path)).to eq %(Include "#{candidate}"\nInclude "#{other}"\n)
        raise 'rejected configuration'
      end
      expect { described_class.check(main, target, candidate, '/usr/sbin/httpd') }.to raise_error('rejected configuration')
      expect(File.read(target)).to eq 'working'
    end
  end

  it 'refuses configurations missing the cookbook site include' do
    Tempfile.create do |main|
      expect { described_class.check(main.path, 'site', 'candidate', 'httpd') }.to raise_error(ArgumentError, /sites-enabled/)
    end
  end
end
