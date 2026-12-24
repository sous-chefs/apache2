# frozen_string_literal: true

include_recipe 'test::default'

root_path = platform_family?('suse') ? '/srv/www/htdocs' : '/var/www/html'
%w(private.html denied.html public.html).each do |page|
  file "#{root_path}/#{page}" do
    content "Apache policy fixture\n"
  end
end

apache2_htpasswd 'staff' do
  users 'demo' => '$2y$10$Ge1zLXlAm28LA8JO7ENnaeisxMjrqDSG9hyk7OlulqOPGd2ZWEJCu'
end

apache2_access 'staff' do
  location '/private.html'
  htpasswd 'staff'
  allow %w(127.0.0.1 ::1)
  notifies :reload, 'apache2_service[default]'
end

apache2_access 'office' do
  location '/denied.html'
  allow %w(192.0.2.0/24 2001:db8::/32)
  notifies :reload, 'apache2_service[default]'
end

apache2_security_headers 'staff' do
  location '/private.html'
  content_security_policy 'default-src' => ["'self'"], 'object-src' => ["'none'"]
  notifies :reload, 'apache2_service[default]'
end
