# frozen_string_literal: true

module Apache2
  module Cookbook
    module TlsPolicy
      CIPHERS = %w(
        ECDHE-ECDSA-AES128-GCM-SHA256 ECDHE-RSA-AES128-GCM-SHA256
        ECDHE-ECDSA-AES256-GCM-SHA384 ECDHE-RSA-AES256-GCM-SHA384
        ECDHE-ECDSA-CHACHA20-POLY1305 ECDHE-RSA-CHACHA20-POLY1305
      ).freeze

      module_function

      def protocols(value)
        tokens = value.downcase.split
        tokens.shift if tokens.first == '-all'
        versions = tokens.map { |token| token.delete_prefix('+') }
        unless versions.any? && (versions - %w(tlsv1.2 tlsv1.3)).empty?
          raise ArgumentError, 'TLS policy accepts TLSv1.2 and TLSv1.3 only'
        end

        '-all ' + versions.uniq.map { |version| "+TLSv#{version.delete_prefix('tlsv')}" }.join(' ')
      end

      def validate!(settings)
        %i(pass_phrase_dialog session_cache session_cache_timeout cipher_suite honor_cipher_order protocol
           insecure_renegotiation strict_sni_vhost_check compression use_stapling stapling_responder_timeout
           stapling_return_responder_errors stapling_cache).each do |key|
          single_line!(settings.public_send(key))
        end
        unless settings.insecure_renegotiation.casecmp?('off') && settings.compression.casecmp?('off')
          raise ArgumentError, 'TLS compression and insecure renegotiation must remain Off'
        end
        suites = settings.cipher_suite.split(':', -1)
        raise ArgumentError, 'TLS requires explicit ECDHE AEAD cipher suites' if suites.empty? || !(suites - CIPHERS).empty?

        settings.directives&.each do |key, value|
          unless key.to_s.match?(/\ASSL[A-Za-z0-9]+\z/i) &&
                 !key.to_s.match?(/\ASSL(?:Proxy)?(?:Protocol|CipherSuite|OpenSSLConfCmd|Compression|InsecureRenegotiation|Engine)\z/i)
            raise ArgumentError, "Unsupported extra TLS directive #{key}"
          end
          single_line!(value.to_s)
        end
        protocols(settings.protocol)
      end

      def single_line!(value)
        raise ArgumentError, 'Expected a single TLS directive value' if value.match?(/[\r\n\x00]/) || value.end_with?('\\')
      end
    end
  end
end
