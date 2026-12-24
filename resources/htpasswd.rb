# frozen_string_literal: true

provides :apache2_htpasswd
unified_mode true
include Apache2::Cookbook::Helpers

property :users, Hash, sensitive: true, required: [:create]
property :group, String, default: lazy { default_apache_group }

action :create do
  contents = Apache2::Cookbook::Policy.password_file(new_resource.users)
  target = password_path
  directory ::File.dirname(target) do
    owner 'root'
    group 'root'
    mode '0711'
  end
  file target do
    owner 'root'
    group new_resource.group
    mode '0640'
    sensitive true
    backup false
    content contents
  end
end

action :delete do
  file password_path do
    sensitive true
    backup false
    action :delete
  end
end

action_class do
  include Apache2::Cookbook::Helpers

  def password_path
    ::File.join("#{apache_dir}-passwords", ".htpasswd-#{Apache2::Cookbook::Policy.identifier(new_resource.name)}")
  end
end
