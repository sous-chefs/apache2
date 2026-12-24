# frozen_string_literal: true

require 'uri'

module Apache2
  module Cookbook
    module WebPaths
      def self.local?(value)
        value.is_a?(String) && value.match?(%r{\A/[a-zA-Z0-9._~/-]*\z}) && !value.include?('//') && (value.split('/') & %w(. ..)).empty?
      end

      def self.redirect?(value)
        return true if local?(value)
        return false unless value.is_a?(String) && value.match?(%r{\Ahttps?://[a-zA-Z0-9.:-]+(?:/.*)?\z})

        uri = URI.parse(value)
        uri.host && uri.port.between?(1, 65_535) && !uri.query && !uri.fragment && (uri.path.empty? || local?(uri.path))
      rescue URI::InvalidURIError
        false
      end
    end
  end
end
