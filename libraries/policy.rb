# frozen_string_literal: true

require 'ipaddr'

module Apache2
  module Cookbook
    module Policy
      module_function

      def identifier(name)
        raise ArgumentError, 'Expected an Apache policy identifier' unless name.is_a?(String) && name.match?(/\A[a-zA-Z0-9][a-zA-Z0-9_.-]*\z/)

        name
      end

      def location(path)
        unless path&.match?(%r{\A/[a-zA-Z0-9_./~-]*\z}) && (path.split('/') & %w(. ..)).empty? && !path.include?('//')
          raise ArgumentError, 'Specify a literal absolute URL path'
        end

        path
      end

      def networks(values)
        values.map do |value|
          raise ArgumentError, 'Specify an IP address or CIDR network' unless value.is_a?(String) && value.match?(%r{\A[0-9a-fA-F.:]+(?:/[0-9]+)?\z})

          IPAddr.new(value)
          value
        end.uniq
      end

      def password_file(users)
        raise ArgumentError, 'Supply at least one htpasswd user' if users.nil? || users.empty?

        users.map do |name, digest|
          unless digest.is_a?(String) && digest.match?(%r{\A\$2[aby]\$(?:0[4-9]|[12][0-9]|3[01])\$[./A-Za-z0-9]{53}\z})
            raise ArgumentError, 'Supply precomputed bcrypt hashes for htpasswd users'
          end

          "#{identifier(name)}:#{digest}\n"
        end.sort.join
      end
    end
  end
end
