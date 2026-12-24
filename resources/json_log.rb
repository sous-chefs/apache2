# frozen_string_literal: true

provides :apache2_json_log
unified_mode true
include Apache2::Cookbook::Helpers

property :config_name, String, name_property: true, regex: /\A[a-zA-Z0-9][a-zA-Z0-9_-]*\z/
property :log_file, String, default: lazy { "#{default_log_dir}/#{config_name}.jsonl" }
property :location, String, default: '/'

action :enable do
  location = new_resource.location
  path = new_resource.log_file
  unless Apache2::Cookbook::WebPaths.local?(location) && location.end_with?('/')
    raise ArgumentError, 'Specify a local URL prefix ending with a slash'
  end
  unless Apache2::Cookbook::WebPaths.local?(path) && !path.end_with?('/')
    raise ArgumentError, 'Specify an absolute JSON log file path'
  end

  apache2_conf "json-log-#{new_resource.config_name}" do
    source 'json_log.conf.erb'
    options log_file: path, location: location
  end
end

action :disable do
  apache2_conf "json-log-#{new_resource.config_name}" do
    action :disable
  end
end

action :delete do
  apache2_conf "json-log-#{new_resource.config_name}" do
    action :delete
  end
end
