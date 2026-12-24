# frozen_string_literal: true

require 'ipaddr'

module Apache2
  module Cookbook
    module ModulePolicy
      module_function

      def guarded_name(*values)
        values.each do |value|
          name = File.basename(value.to_s).downcase.delete_prefix('mod_').delete_suffix('.so').delete_suffix('_module')
          return name if %w(info dumpio example proxy_connect).include?(name)
        end
        nil
      end

      def validate_modules(modules, acknowledgements)
        Array(modules).each do |mod|
          name = guarded_name(mod)
          next unless name && !acknowledgements.include?(name)

          raise ArgumentError, "Review the risks of mod_#{name} and include '#{name}' in acknowledged_modules before enabling it"
        end
      end

      def validate_proxy_clients(rule)
        provider, *addresses = rule.strip.downcase.split
        return if provider == 'local' && addresses.empty?
        return if provider == 'all' && addresses == ['denied']

        if provider == 'ip' && !addresses.empty?
          ranges = addresses.map do |value|
            raise ArgumentError, 'Use full IP addresses or CIDR networks' unless value.match?(%r{\A[0-9a-f.:]+(?:/[0-9]+)?\z})

            IPAddr.new(value).to_range
          end
          ranges.group_by { |range| range.first.family }.each_value do |family|
            next_ip = 0
            family.sort_by { |range| range.first.to_i }.each do |range|
              break if range.first.to_i > next_ip

              next_ip = [next_ip, range.last.to_i + 1].max
            end
            bits = family.first.first.ipv4? ? 32 : 128
            raise ArgumentError, 'Forward proxy cannot permit every address' if next_ip == 2**bits
          end
          return
        end

        raise ArgumentError, 'Restrict forward proxy clients with Require local, ip or all denied'
      end
    end
  end
end
