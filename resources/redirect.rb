# frozen_string_literal: true

provides :haproxy_redirect
unified_mode true
use '_partial/_config_file'
use '_partial/_http_policy'

property :code, Integer, default: 301, equal_to: [301, 302, 303, 307, 308]
property :prefix, String, regex: %r{\Ahttps?://[A-Za-z0-9.-]+(?::\d+)?(?:/[A-Za-z0-9_./~-]*)?\z}
property :location, String, regex: %r{\A(?:https?://[A-Za-z0-9.-]+(?::\d+)?(?:/|$)|/(?!/))[A-Za-z0-9_./~?=&-]*\z}
property :if_acl, String, regex: /\A[A-Za-z0-9_.:-]+\z/

action_class do
  include Haproxy::Cookbook::ResourceHelpers
  include Haproxy::Cookbook::HttpPolicy
end

action :create do
  raise ArgumentError, 'Select prefix or location, never both' if new_resource.prefix && new_resource.location

  target = if new_resource.prefix
             "prefix #{new_resource.prefix}"
           elsif new_resource.location
             "location #{new_resource.location}"
           else
             'scheme https'
           end

  conditions = []
  conditions << new_resource.if_acl if new_resource.if_acl
  conditions << '!{ ssl_fc }' if target == 'scheme https'
  condition = conditions.empty? ? '' : " if #{conditions.join(' ')}"
  add_policy(:redirect, ["http-request redirect #{target} code #{new_resource.code}#{condition}"])
end

action :delete do
  delete_policy(:redirect)
end
