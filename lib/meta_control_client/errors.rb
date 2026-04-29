# frozen_string_literal: true

module MetaControlClient
  module Errors
    class Error < StandardError; end
    class ConfigurationError < Error; end
    class TransportError     < Error; end
    class AuthError          < Error; end
    class ValidationError    < Error; end
    class RateLimited        < Error; end
  end
end
