# frozen_string_literal: true

module MetaControlClient
  class FeedbacksController < ApplicationController
    def create
      payload = {
        comment: params.require(:comment).to_s.strip,
        context: context_payload
      }
      idem_key = SecureRandom.uuid

      if MetaControlClient.config.async_delivery
        MetaControlClient::DeliverFeedbackJob.perform_later(payload, idempotency_key: idem_key)
        render json: { status: "queued" }, status: :accepted
      else
        result = MetaControlClient::Client.new.post_feedback(payload, idempotency_key: idem_key)
        render json: result, status: :created
      end
    end
  end
end
