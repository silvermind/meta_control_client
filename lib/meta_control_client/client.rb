# frozen_string_literal: true

require "faraday"
require "json"
require "securerandom"

module MetaControlClient
  class Client
    USER_AGENT = "meta_control_client/#{VERSION} (ruby/#{RUBY_VERSION})"

    def initialize(config: MetaControlClient.config)
      @config = config
    end

    def health
      response = perform { connection.get("/api/v1/health") }
      handle_json(response)
    end

    def get_drawer(context)
      response = perform do
        connection.post("/api/v1/drawer") do |req|
          req.headers["Content-Type"] = "application/json"
          req.headers["Accept"]       = "text/html"
          req.body                    = JSON.dump(context: context)
        end
      end

      raise_for_status!(response)
      response.body
    end

    def post_feedback(payload, idempotency_key: SecureRandom.uuid)
      response = perform do
        connection.post("/api/v1/feedbacks") do |req|
          req.headers["Content-Type"]    = "application/json"
          req.headers["Accept"]          = "application/json"
          req.headers["Idempotency-Key"] = idempotency_key
          req.body                       = JSON.dump(payload)
        end
      end

      handle_json(response)
    end

    private

    attr_reader :config

    def connection
      @connection ||= Faraday.new(url: config.mc_url) do |c|
        c.request :authorization, "Bearer", config.api_key
        c.headers["User-Agent"] = USER_AGENT
        c.options.timeout       = config.timeout_seconds
        c.options.open_timeout  = config.open_timeout_seconds
        c.adapter Faraday.default_adapter
      end
    end

    def perform
      yield
    rescue Faraday::TimeoutError, Faraday::ConnectionFailed => e
      raise Errors::TransportError, "#{e.class}: #{e.message}"
    end

    def handle_json(response)
      raise_for_status!(response)
      parse_json(response.body)
    end

    def raise_for_status!(response)
      case response.status
      when 200..299        then nil
      when 401             then raise Errors::AuthError,       "401 #{safe_body(response)}"
      when 403             then raise Errors::AuthError,       "403 #{safe_body(response)}"
      when 422             then raise Errors::ValidationError, "422 #{safe_body(response)}"
      when 429             then raise Errors::RateLimited,     "429 #{safe_body(response)}"
      else                      raise Errors::TransportError,  "#{response.status} #{safe_body(response)}"
      end
    end

    def parse_json(body)
      return {} if body.nil? || body.empty?

      JSON.parse(body)
    rescue JSON::ParserError => e
      raise Errors::TransportError, "non-JSON response: #{e.message}"
    end

    def safe_body(response)
      body = response.body.to_s
      body.length > 500 ? body[0, 500] + "…" : body
    end
  end
end
