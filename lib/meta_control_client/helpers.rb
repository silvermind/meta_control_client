# frozen_string_literal: true

module MetaControlClient
  module Helpers
    # Renders the offcanvas trigger + shell. Body is fetched async by the
    # gem's vanilla JS from the engine's drawer endpoint.
    def meta_control_drawer
      return "".html_safe unless mc_visible?

      render partial: "meta_control_client/shared/shell",
             locals:  { context: meta_control_context }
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
