# frozen_string_literal: true

module MetaControlClient
  module Context
    extend ActiveSupport::Concern if defined?(ActiveSupport::Concern)

    def meta_control_context
      {
        host_path:            request.path,
        host_controller_path: params[:controller],
        host_action:          action_name
      }
    end
  end
end
