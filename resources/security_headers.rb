# frozen_string_literal: true

provides :apache2_security_headers
unified_mode true

property :location, String, required: [:enable]
property :headers, Hash, default: {
  'X-Content-Type-Options' => 'nosniff',
  'Referrer-Policy' => 'strict-origin-when-cross-origin',
}
property :content_security_policy, Hash
property :report_only, [true, false], default: false

action :enable do
  settings = { location: Apache2::Cookbook::Policy.location(new_resource.location), headers: response_headers }
  target = snippet
  apache2_module 'headers' do
    conf false
  end

  apache2_conf target do
    source 'security_headers.conf.erb'
    options settings
  end
end

action :disable do
  apache2_conf snippet do
    action :disable
  end
end

action :delete do
  apache2_conf snippet do
    action :delete
  end
end

action_class do
  def snippet
    "headers-#{Apache2::Cookbook::Policy.identifier(new_resource.name)}"
  end

  def response_headers
    supported = %w(X-Content-Type-Options Referrer-Policy X-Frame-Options Strict-Transport-Security Permissions-Policy
                   Cross-Origin-Opener-Policy Cross-Origin-Resource-Policy Cross-Origin-Embedder-Policy)
    result = new_resource.headers.dup
    result.each do |name, value|
      raise ArgumentError, 'Unsupported security header' unless supported.include?(name)
      unless value.is_a?(String) && value.match?(%r{\A[a-zA-Z0-9,;:./=_ ()*-]+\z}) && !value.strip.empty? && !value.strip.downcase.start_with?('expr=')
        raise ArgumentError, "Invalid header value for #{name}"
      end
    end

    if new_resource.content_security_policy
      header = new_resource.report_only ? 'Content-Security-Policy-Report-Only' : 'Content-Security-Policy'
      result[header] = csp_value(new_resource.content_security_policy)
    elsif new_resource.report_only
      raise ArgumentError, 'report_only requires a content_security_policy'
    end
    raise ArgumentError, 'Set at least one header or content_security_policy' if result.empty?

    result
  end

  def csp_value(policy)
    raise ArgumentError, 'Provide at least one CSP directive' if policy.empty?

    policy.map do |directive, sources|
      unless directive.is_a?(String) && directive.match?(/\A[a-z][a-z0-9-]*\z/) && sources.is_a?(Array)
        raise ArgumentError, 'Expected CSP directives with arrays of sources'
      end
      unless sources.all? { |source| source.is_a?(String) && source.match?(%r{\A[A-Za-z0-9_+*/:.='-]+\z}) }
        raise ArgumentError, "Invalid source in #{directive}"
      end

      [directive, *sources].join(' ')
    end.join('; ')
  end
end
