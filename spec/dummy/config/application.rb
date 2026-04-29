# frozen_string_literal: true

require_relative "boot"

require "rails"
require "action_controller/railtie"
require "action_view/railtie"
require "active_job/railtie"

Bundler.require(*Rails.groups)

require "meta_control_client"
# Ensure the engine class exists before Rails::Application.initialize!
# runs — otherwise its initializers never fire (this matters when a
# lib-only spec already locked the gem entrypoint before Rails was up).
require "meta_control_client/engine"

module Dummy
  class Application < Rails::Application
    config.load_defaults Rails::VERSION::STRING.to_f
    config.root              = File.expand_path("..", __dir__)
    config.eager_load        = false
    config.cache_classes     = true
    config.consider_all_requests_local = true
    config.secret_key_base   = "dummy" * 12
    config.hosts.clear
    config.action_dispatch.show_exceptions = :rescuable
    config.logger            = Logger.new($stdout)
    config.logger.level      = Logger::WARN

    config.action_controller.allow_forgery_protection = false
    config.active_job.queue_adapter = :test

    # Engine assets aren't needed for spec runs.
    config.assets = nil if config.respond_to?(:assets=)
  end
end
