# frozen_string_literal: true

provides :apache2_mod_proxy
unified_mode true

property :proxy_requests, String,
         default: 'Off',
         regex: /\A(?:on|off)\z/i,
         description: 'Value for the Apache ProxyRequests directive.'

property :allow_forward_proxy, [true, false],
         default: false,
         description: 'Permit forward proxying with an explicit client restriction.'

property :require, String,
         regex: /\A[^\r\n\0]+\z/,
         default: 'all denied',
         description: '[See mod_proxy access](https://httpd.apache.org/docs/trunk/mod/mod_proxy.html#access)'

property :add_default_charset, String,
         default: 'off',
         regex: /\A[a-zA-Z0-9_.-]+\z/,
         description: 'Add the default Charachter set'

property :proxy_via, String,
         equal_to: %w( Off On Full Block ),
         default: 'On',
         description: 'Enable/disable the handling of HTTP/1.1 "Via:" headers.'

action :create do
  if new_resource.proxy_requests.casecmp?('On')
    raise ArgumentError, 'ProxyRequests On requires allow_forward_proxy true' unless new_resource.allow_forward_proxy

    Apache2::Cookbook::ModulePolicy.validate_proxy_clients(new_resource.require)
  end

  template ::File.join(apache_dir, 'mods-available', 'proxy.conf') do
    source 'mods/proxy.conf.erb'
    cookbook 'apache2'
    variables(
      proxy_requests: new_resource.proxy_requests,
      require: new_resource.require,
      add_default_charset: new_resource.add_default_charset,
      proxy_via: new_resource.proxy_via
    )
  end
end

action :delete do
  remove_module_configuration 'proxy'
end

action_class do
  include Apache2::Cookbook::Helpers
end
