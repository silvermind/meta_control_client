# frozen_string_literal: true

require "logger"

module MetaControlClient
  class Configuration
    attr_accessor :api_key, :app_slug, :mc_url, :environment,
                  :enabled, :visible_to, :timeout_seconds,
                  :open_timeout_seconds, :async_delivery, :logger

    def initialize
      @enabled              = true
      @timeout_seconds      = 2.0
      @open_timeout_seconds = 1.0
      @async_delivery       = true
      @visible_to           = ->(_controller) { true }
      @environment          = defined?(Rails) ? Rails.env.to_s : "development"
      @logger               = defined?(Rails) && Rails.respond_to?(:logger) ? Rails.logger : Logger.new($stdout)
    end

    def validate!
      raise Errors::ConfigurationError, "api_key required"  if blank?(api_key)
      raise Errors::ConfigurationError, "app_slug required" if blank?(app_slug)
      raise Errors::ConfigurationError, "mc_url required"   if blank?(mc_url)

      unless api_key.match?(/\Amc_(prod|int|dev)_[a-f0-9]+\z/)
        raise Errors::ConfigurationError, "api_key must match mc_<env>_<hex>"
      end
    end

    def inspect
      "#<MetaControlClient::Configuration app_slug=#{app_slug.inspect} " \
        "mc_url=#{mc_url.inspect} environment=#{environment.inspect} " \
        "api_key=#{redacted_api_key.inspect}>"
    end

    private

    def blank?(value)
      value.nil? || value.to_s.strip.empty?
    end

    def redacted_api_key
      return nil if api_key.nil?

      api_key.sub(/\A(mc_[a-z]+_).+\z/, '\1***')
    end
  end
end
