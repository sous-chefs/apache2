# frozen_string_literal: true

provides :apache2_brotli
unified_mode true

property :config_name, String, name_property: true, regex: /\A[a-zA-Z0-9][a-zA-Z0-9_-]*\z/
property :location, String
property :mime_types, Array, default: %w(text/css text/javascript application/javascript image/svg+xml)

action :enable do
  raise ArgumentError, 'Specify a local URL path for Brotli' unless Apache2::Cookbook::WebPaths.local?(new_resource.location)

  types = new_resource.mime_types
  unless types.any? && types.all? { |type| type.is_a?(String) && type.match?(%r{\A[\w.+-]+/[\w.+-]+\z}) }
    raise ArgumentError, 'Specify a non-empty list of MIME types'
  end

  %w(filter brotli).each do |mod|
    apache2_module mod do
      conf false
    end
  end

  apache2_conf "brotli-#{new_resource.config_name}" do
    source 'brotli.conf.erb'
    options location: new_resource.location, mime_types: types.uniq
  end
end

action :disable do
  apache2_conf "brotli-#{new_resource.config_name}" do
    action :disable
  end
end

action :delete do
  apache2_conf "brotli-#{new_resource.config_name}" do
    action :delete
  end
end
