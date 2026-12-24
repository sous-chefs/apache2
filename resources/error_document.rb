# frozen_string_literal: true

provides :apache2_error_document
unified_mode true

property :config_name, String, name_property: true, regex: /\A[a-zA-Z0-9][a-zA-Z0-9_-]*\z/
property :location, String, default: '/'
property :documents, Hash

action :enable do
  raise ArgumentError, 'Specify a local URL path for location' unless Apache2::Cookbook::WebPaths.local?(new_resource.location)

  documents = new_resource.documents
  unless documents && !documents.empty? && documents.all? { |code, path| code.is_a?(Integer) && code.between?(400, 599) && Apache2::Cookbook::WebPaths.local?(path) }
    raise ArgumentError, 'Map HTTP error status integers to local URL paths'
  end

  apache2_conf "errors-#{new_resource.config_name}" do
    source 'error_document.conf.erb'
    options location: new_resource.location, documents: documents.sort
  end
end

action :disable do
  apache2_conf "errors-#{new_resource.config_name}" do
    action :disable
  end
end

action :delete do
  apache2_conf "errors-#{new_resource.config_name}" do
    action :delete
  end
end
