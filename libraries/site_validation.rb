# frozen_string_literal: true

require 'tempfile'

module Apache2
  module Cookbook
    module SiteValidation
      module_function

      def check(main, destination, candidate, binary)
        config = File.read(main)
        include_sites = %r{^[ \t]*IncludeOptional[ \t]+sites-enabled/\*\.conf[ \t]*$}
        raise ArgumentError, 'Expected one sites-enabled include in Apache configuration' unless config.scan(include_sites).size == 1

        sites = Dir.glob(File.join(File.dirname(destination), '*.conf'))
        includes = (sites | [destination]).sort.map do |site|
          path = site == destination ? candidate : site
          raise ArgumentError, 'Unexpected Apache configuration path' unless path.match?(%r{\A/[\w./+-]+\z})

          %(Include "#{path}")
        end
        Tempfile.create(['apache-site-', '.conf']) do |temp|
          temp.write(config.sub(include_sites) { includes.join("\n") })
          temp.close
          Mixlib::ShellOut.new(binary, '-t', '-f', temp.path).run_command.error!
          true
        end
      end
    end
  end
end
