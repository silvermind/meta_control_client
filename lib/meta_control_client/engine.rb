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
    # Note: drawer CSS + JS are inlined into the shell partial (see
    # _shell.html.erb / Helpers.drawer_{css,js}) so this gem doesn't
    # depend on the host using Sprockets/Propshaft/importmap/esbuild.
  end
end

require_relative "context"
require_relative "helpers"
