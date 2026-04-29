# frozen_string_literal: true

require "rails/engine"

module MetaControlClient
  class Engine < ::Rails::Engine
    isolate_namespace MetaControlClient

    initializer "meta_control_client.helpers" do
      ActiveSupport.on_load(:action_controller_base) do
        helper MetaControlClient::Helpers if defined?(MetaControlClient::Helpers)
      end
    end

    initializer "meta_control_client.assets" do |app|
      next unless app.config.respond_to?(:assets)

      app.config.assets.precompile += %w[meta_control_client.js meta_control_client.css]
    end
  end
end

require_relative "context"
require_relative "helpers"
