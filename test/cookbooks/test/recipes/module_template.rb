# frozen_string_literal: true

apt_update 'update'

apache2_install 'default' do
  notifies :restart, 'apache2_service[default]'
end

apache2_module 'info' do
  acknowledge_risk true
  conf true
  template_cookbook 'test'
  notifies :reload, 'apache2_service[default]'
end

apache2_service 'default' do
  action %i(enable start)
end
