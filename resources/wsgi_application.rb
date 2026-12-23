# frozen_string_literal: true

provides :apache2_wsgi_application
unified_mode true
include Apache2::Cookbook::Helpers

property :application_name, String, name_property: true, regex: /\A[a-zA-Z0-9][a-zA-Z0-9_.-]*\z/
property :server_name, String, required: [:create], regex: /\A[a-zA-Z0-9][a-zA-Z0-9.-]*\z/
property :script, String, required: [:create], regex: %r{\A/[a-zA-Z0-9_./+-]+\.wsgi\z}
property :python_home, String, regex: %r{\A/[a-zA-Z0-9_./+-]+\z}
property :processes, Integer, default: 1, callbacks: { 'must be positive' => :positive?.to_proc }
property :threads, Integer, default: 5, callbacks: { 'must be positive' => :positive?.to_proc }

action :create do
  template "#{apache_dir}/sites-enabled/wsgi-#{new_resource.application_name}.conf" do
    cookbook 'apache2'
    source 'wsgi_application.conf.erb'
    mode '0644'
    variables(app: new_resource)
  end

  # A previous failed validation may have left an unchanged invalid file.
  # A read-only check must not mark this resource updated on every converge.
  validator = platform_family?('debian') ? apachectl : apache_binary
  shell_out!(validator, '-t') unless Chef::Config[:why_run]
end

action :delete do
  file "#{apache_dir}/sites-enabled/wsgi-#{new_resource.application_name}.conf" do
    action :delete
  end
end
