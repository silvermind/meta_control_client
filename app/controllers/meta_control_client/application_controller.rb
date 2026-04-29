# frozen_string_literal: true

module MetaControlClient
  class ApplicationController < ::ApplicationController
    protect_from_forgery with: :exception

    private

    # Builds the §8 schema payload from the host page's controller info,
    # which the host passes via query params or hidden form fields.
    def context_payload
      controller_path = params[:host_controller_path].to_s
      {
        schema:      "mc.context/v1",
        app_slug:    MetaControlClient.config.app_slug,
        environment: MetaControlClient.config.environment,
        request: {
          id:        request.request_id,
          method:    request.method,
          path:      params[:host_path].presence || request.path,
          namespace: namespace_for(controller_path),
          controller: controller_path,
          action:    params[:host_action].to_s,
          referrer:  request.referrer
        },
        client: {
          gem_version: MetaControlClient::VERSION,
          ruby:        RUBY_VERSION,
          rails:       (defined?(Rails) ? Rails.version : nil)
        }
      }
    end

    def namespace_for(controller_path)
      parts = controller_path.split("/")
      parts.size > 1 ? parts[0..-2].join("/") : ""
    end
  end
end
