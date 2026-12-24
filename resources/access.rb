# frozen_string_literal: true

provides :apache2_access
unified_mode true

property :location, String, required: [:enable]
property :allow, Array, default: []
property :htpasswd, String
property :realm, String, default: 'Restricted', regex: /\A[A-Za-z0-9 _.-]+\z/

action :enable do
  policy = Apache2::Cookbook::Policy
  networks = policy.networks(new_resource.allow)
  password_id = policy.identifier(new_resource.htpasswd) if new_resource.htpasswd
  raise ArgumentError, 'Set allow, htpasswd or both' if networks.empty? && !password_id

  settings = { location: policy.location(new_resource.location), networks: networks, password_id: password_id, realm: new_resource.realm }
  apache2_conf snippet do
    source 'access.conf.erb'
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
    "access-#{Apache2::Cookbook::Policy.identifier(new_resource.name)}"
  end
end
