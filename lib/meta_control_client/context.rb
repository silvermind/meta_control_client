# frozen_string_literal: true

module MetaControlClient
  # Controller concern that exposes the current request's route info to
  # views as a `meta_control_context` helper. Include in the host's
  # ApplicationController.
  module Context
    if defined?(ActiveSupport::Concern)
      extend ActiveSupport::Concern

      included do
        # `meta_control_drawer` (the view helper) reads this. Without
        # `helper_method`, the method exists on the controller but views
        # can't see it.
        helper_method :meta_control_context if respond_to?(:helper_method)
      end
    end

    def meta_control_context
      {
        host_path:            request.path,
        host_controller_path: params[:controller],
        host_action:          action_name
      }
    end
  end
end
