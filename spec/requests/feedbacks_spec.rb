# frozen_string_literal: true

require "rails_helper"

RSpec.describe "POST /meta_control/feedbacks", type: :request do
  let(:base_params) do
    {
      comment:              "The refund button is hidden on mobile.",
      host_path:            "/orders/42",
      host_controller_path: "orders",
      host_action:          "show"
    }
  end

  context "sync delivery" do
    before { configure_client!(async_delivery: false) }

    it "POSTs to MC and returns the MC response" do
      stub_post_feedbacks(status: 201,
                          response_body: { id: 999, status: "open", admin_url: "https://x" })

      post "/meta_control/feedbacks", params: base_params

      expect(response).to have_http_status(:created)
      expect(JSON.parse(response.body)).to include("id" => 999, "status" => "open")
      expect(WebMock).to have_requested(:post, "#{StubMetaControl::MC_URL}/api/v1/feedbacks")
        .with { |req|
          body = JSON.parse(req.body)
          body["comment"] == base_params[:comment] &&
            body["context"]["request"]["controller"] == "orders"
        }
    end

    it "fails the host request when MC errors (sync mode propagates)" do
      stub_post_feedbacks(status: 500, response_body: "boom")

      expect {
        post "/meta_control/feedbacks", params: base_params
      }.to raise_error(MetaControlClient::Errors::TransportError)
    end
  end

  context "async delivery (production default)" do
    before { configure_client!(async_delivery: true) }

    it "enqueues a DeliverFeedbackJob and returns 202 immediately" do
      ActiveJob::Base.queue_adapter.enqueued_jobs.clear

      post "/meta_control/feedbacks", params: base_params

      expect(response).to have_http_status(:accepted)
      expect(JSON.parse(response.body)).to eq("status" => "queued")
      expect(ActiveJob::Base.queue_adapter.enqueued_jobs.size).to eq(1)
      job = ActiveJob::Base.queue_adapter.enqueued_jobs.first
      expect(job[:job]).to eq(MetaControlClient::DeliverFeedbackJob)
    end

    it "rejects an empty comment" do
      post "/meta_control/feedbacks", params: base_params.merge(comment: nil)
      expect(response.status).to eq(400).or eq(500)
    end
  end
end
