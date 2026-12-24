# frozen_string_literal: true

provides :apache2_redirect
unified_mode true

property :config_name, String, name_property: true, regex: /\A[a-zA-Z0-9][a-zA-Z0-9_-]*\z/
property :from_path, String
property :destination, String
property :status, Integer, default: 302, equal_to: [301, 302, 303, 307, 308]

action :enable do
  from = new_resource.from_path
  target = new_resource.destination
  raise ArgumentError, 'Specify a local redirect path' unless Apache2::Cookbook::WebPaths.local?(from)
  raise ArgumentError, 'Specify a local path or HTTP(S) URL' unless Apache2::Cookbook::WebPaths.redirect?(target)
  raise ArgumentError, 'Redirect paths must have matching trailing slashes' if from.end_with?('/') != target.end_with?('/')
  raise ArgumentError, 'Redirect target matches its own prefix' if target == from || target.start_with?("#{from.delete_suffix('/')}/")

  apache2_conf "redirect-#{new_resource.config_name}" do
    source 'redirect.conf.erb'
    options status: new_resource.status, from_path: from, destination: target
  end
end

action :disable do
  apache2_conf "redirect-#{new_resource.config_name}" do
    action :disable
  end
end

action :delete do
  apache2_conf "redirect-#{new_resource.config_name}" do
    action :delete
  end
end
