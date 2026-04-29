# frozen_string_literal: true

require "spec_helper"
require "meta_control_client"

RSpec.describe MetaControlClient::Client do
  let(:context) do
    {
      schema:      "mc.context/v1",
      app_slug:    "my-app",
      environment: "development",
      request: {
        id: "abc123", method: "GET", path: "/orders/42",
        namespace: "", controller: "orders", action: "show",
        referrer: nil
      },
      client: { gem_version: MetaControlClient::VERSION,
                ruby: RUBY_VERSION, rails: nil }
    }
  end
  let(:payload) { { comment: "Refund button hidden on mobile.", context: context } }

  before { configure_client! }

  describe "#post_feedback (Spike A)" do
    context "happy path" do
      let!(:stub) { stub_post_feedbacks }

      it "POSTs to /api/v1/feedbacks with Bearer auth, JSON body, and Idempotency-Key" do
        described_class.new.post_feedback(payload, idempotency_key: "11111111-2222-3333-4444-555555555555")

        expect(WebMock).to have_requested(:post, "#{StubMetaControl::MC_URL}/api/v1/feedbacks")
          .with(
            headers: {
              "Authorization"   => /\ABearer mc_dev_/,
              "Content-Type"    => "application/json",
              "Idempotency-Key" => "11111111-2222-3333-4444-555555555555",
              "Accept"          => "application/json"
            },
            body: JSON.dump(payload)
          ).once
      end

      it "auto-generates an Idempotency-Key when none is provided" do
        described_class.new.post_feedback(payload)

        expect(WebMock).to have_requested(:post, "#{StubMetaControl::MC_URL}/api/v1/feedbacks")
          .with { |req| req.headers["Idempotency-Key"] =~ /\A[0-9a-f-]{36}\z/ }
      end

      it "returns the parsed JSON response" do
        result = described_class.new.post_feedback(payload)

        expect(result).to include("id" => 123, "status" => "open")
        expect(result["admin_url"]).to match(%r{/admin/feedbacks/123})
      end

      it "sends a User-Agent that identifies the gem version" do
        described_class.new.post_feedback(payload)

        expect(WebMock).to have_requested(:post, "#{StubMetaControl::MC_URL}/api/v1/feedbacks")
          .with(headers: { "User-Agent" => /\Ameta_control_client\/#{Regexp.escape(MetaControlClient::VERSION)}/ })
      end
    end

    context "auth failures" do
      it "raises AuthError on 401" do
        stub_post_feedbacks(status: 401, response_body: { error: "unauthorized" })
        expect { described_class.new.post_feedback(payload) }
          .to raise_error(MetaControlClient::Errors::AuthError, /401/)
      end

      it "raises AuthError on 403 (app_slug mismatch)" do
        stub_post_feedbacks(status: 403, response_body: { error: "forbidden", reason: "app_slug mismatch" })
        expect { described_class.new.post_feedback(payload) }
          .to raise_error(MetaControlClient::Errors::AuthError, /403.*mismatch/m)
      end
    end

    context "validation and rate limiting" do
      it "raises ValidationError on 422" do
        stub_post_feedbacks(status: 422, response_body: { errors: ["comment is required"] })
        expect { described_class.new.post_feedback(payload) }
          .to raise_error(MetaControlClient::Errors::ValidationError, /422/)
      end

      it "raises RateLimited on 429" do
        stub_post_feedbacks(status: 429, response_body: { error: "rate limited" })
        expect { described_class.new.post_feedback(payload) }
          .to raise_error(MetaControlClient::Errors::RateLimited, /429/)
      end
    end

    context "transport failures" do
      it "raises TransportError on 5xx" do
        stub_post_feedbacks(status: 500, response_body: "boom")
        expect { described_class.new.post_feedback(payload) }
          .to raise_error(MetaControlClient::Errors::TransportError, /500/)
      end

      it "raises TransportError on connection failure" do
        WebMock.stub_request(:post, "#{StubMetaControl::MC_URL}/api/v1/feedbacks")
               .to_raise(Faraday::ConnectionFailed.new("nope"))
        expect { described_class.new.post_feedback(payload) }
          .to raise_error(MetaControlClient::Errors::TransportError, /ConnectionFailed/)
      end

      it "raises TransportError on timeout" do
        WebMock.stub_request(:post, "#{StubMetaControl::MC_URL}/api/v1/feedbacks")
               .to_timeout
        expect { described_class.new.post_feedback(payload) }
          .to raise_error(MetaControlClient::Errors::TransportError)
      end
    end

    context "idempotent retry semantics (round-trip)" do
      let(:idem_key) { "deadbeef-1111-2222-3333-444444444444" }

      it "sends the same Idempotency-Key on caller-driven retry" do
        # First attempt: server fails
        stub_first  = WebMock.stub_request(:post, "#{StubMetaControl::MC_URL}/api/v1/feedbacks")
                             .with(headers: { "Idempotency-Key" => idem_key })
                             .to_return(status: 500, body: "boom").then
                             .to_return(status: 200,
                                        headers: { "Content-Type" => "application/json" },
                                        body: JSON.dump(id: 999, status: "open", admin_url: "x"))

        client = described_class.new

        expect { client.post_feedback(payload, idempotency_key: idem_key) }
          .to raise_error(MetaControlClient::Errors::TransportError)

        result = client.post_feedback(payload, idempotency_key: idem_key)
        expect(result["id"]).to eq(999)

        expect(WebMock).to have_requested(:post, "#{StubMetaControl::MC_URL}/api/v1/feedbacks")
          .with(headers: { "Idempotency-Key" => idem_key }).twice
      end
    end
  end

  describe "#health" do
    it "returns the parsed body on 200" do
      stub_get_health
      expect(described_class.new.health).to include("status" => "ok")
    end

    it "raises on non-200" do
      stub_get_health(status: 503, body: { status: "down" })
      expect { described_class.new.health }
        .to raise_error(MetaControlClient::Errors::TransportError, /503/)
    end
  end
end
