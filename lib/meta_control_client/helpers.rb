# frozen_string_literal: true

module MetaControlClient
  module Helpers
    # Renders the offcanvas trigger + shell. Body is fetched async by the
    # gem's vanilla JS from the engine's drawer endpoint. CSS and JS are
    # inlined so the helper works in any Rails host regardless of asset
    # pipeline (Sprockets, Propshaft, importmap, esbuild).
    def meta_control_drawer
      return "".html_safe unless mc_visible?

      render partial: "meta_control_client/shared/shell",
             locals:  { context: meta_control_context }
    end

    # Returns the gem's drawer stylesheet contents, memoized.
    def self.drawer_css
      @drawer_css ||= File.read(asset_path("stylesheets/meta_control_client.css"))
    end

    # Returns the gem's drawer JS contents, memoized.
    def self.drawer_js
      @drawer_js ||= File.read(asset_path("javascripts/meta_control_client.js"))
    end

    def self.asset_path(relative)
      MetaControlClient::Engine.root.join("app/assets", relative)
    end

    private

    def mc_visible?
      return false unless MetaControlClient.config.enabled

      MetaControlClient.config.visible_to.call(self)
    rescue MetaControlClient::Errors::ConfigurationError
      false
    end
  end
end
