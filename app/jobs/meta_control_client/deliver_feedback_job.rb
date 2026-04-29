# frozen_string_literal: true

module MetaControlClient
  class DeliverFeedbackJob < ActiveJob::Base
    queue_as :default

    retry_on MetaControlClient::Errors::TransportError, wait: :polynomially_longer, attempts: 5
    discard_on MetaControlClient::Errors::AuthError,
               MetaControlClient::Errors::ValidationError

    def perform(payload, idempotency_key:)
      MetaControlClient::Client.new.post_feedback(payload, idempotency_key: idempotency_key)
    end
  end
end
