# frozen_string_literal: true

provides :apache2_mod_proxy_balancer
unified_mode true

property :status_location, String,
         default: '/balancer-manager',
         description: 'URL path for the balancer status handler.'

property :set_handler, String,
         default: 'balancer-manager',
         description: 'Apache handler used for this location.'

property :require, String,
         default: 'local',
         description: 'For full description see https://httpd.apache.org/docs/2.4/mod/mod_authz_core.html#require'

property :balancer_name, String, default: 'cluster', regex: /\A[a-zA-Z0-9][a-zA-Z0-9_-]*\z/
property :members, Array, default: []
property :health_check_path, String, regex: %r{\A/(?:[a-zA-Z0-9._~-]+/)*[a-zA-Z0-9._~-]*\z}
property :health_check_interval, Integer, default: 30, callbacks: { 'must be positive' => :positive?.to_proc }
property :health_check_failures, Integer, default: 1, callbacks: { 'must be positive' => :positive?.to_proc }
property :health_check_passes, Integer, default: 1, callbacks: { 'must be positive' => :positive?.to_proc }

action :create do
  raise ArgumentError, 'Health checks require members' if new_resource.health_check_path && new_resource.members.empty?
  raise ArgumentError, 'Duplicate balancer members' unless new_resource.members.uniq.size == new_resource.members.size

  new_resource.members.each do |url|
    pattern = %r{\Ahttp://[a-zA-Z0-9][a-zA-Z0-9.-]*(?::(\d{1,5}))?\z}
    match = url.match(pattern) if url.is_a?(String)
    raise ArgumentError, 'Expected HTTP member origin with optional port' unless match && (!match[1] || (1..65_535).cover?(match[1].to_i))
  end

  template ::File.join(apache_dir, 'mods-available', 'proxy_balancer.conf') do
    source 'mods/proxy_balancer.conf.erb'
    cookbook 'apache2'
    variables(
      status_location: new_resource.status_location,
      set_handler: new_resource.set_handler,
      require: new_resource.require,
      pool: new_resource
    )
  end
end

action :delete do
  remove_module_configuration 'proxy_balancer'
end

action_class do
  include Apache2::Cookbook::Helpers
end
