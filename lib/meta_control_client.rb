# frozen_string_literal: true

require_relative "meta_control_client/version"
require_relative "meta_control_client/errors"
require_relative "meta_control_client/configuration"
require_relative "meta_control_client/client"

module MetaControlClient
  class << self
    def configure
      @configuration ||= Configuration.new
      yield @configuration if block_given?
      @configuration.validate! if @configuration.enabled
      @configuration
    end

    def config
      @configuration or raise Errors::ConfigurationError, "MetaControlClient not configured — call MetaControlClient.configure first"
    end

    def reset!
      @configuration = nil
    end
  end
end

require_relative "meta_control_client/engine" if defined?(Rails)
