# frozen_string_literal: true

require "spec_helper"
require "meta_control_client"

RSpec.describe MetaControlClient::Client, "#get_drawer (Spike B)" do
  let(:context) do
    {
      schema:      "mc.context/v1",
      app_slug:    "my-app",
      environment: "development",
      request: {
        id: "abc123", method: "GET", path: "/orders/42",
        namespace: "", controller: "orders", action: "show",
        referrer: "https://my-app.example/dashboard"
      },
      client: { gem_version: MetaControlClient::VERSION,
                ruby: RUBY_VERSION, rails: nil }
    }
  end

  before { configure_client! }

  context "happy path" do
    let!(:stub) { stub_get_drawer(body: "<div class='mc-drawer-section' data-stub='1'>hi</div>") }

    it "POSTs to /api/v1/drawer with the context payload and Bearer auth" do
      described_class.new.get_drawer(context)

      expect(WebMock).to have_requested(:post, "#{StubMetaControl::MC_URL}/api/v1/drawer")
        .with(
          headers: {
            "Authorization" => /\ABearer mc_dev_/,
            "Content-Type"  => "application/json",
            "Accept"        => "text/html"
          },
          body: JSON.dump(context: context)
        ).once
    end

    it "returns the HTML fragment as a string" do
      result = described_class.new.get_drawer(context)
      expect(result).to include("data-stub='1'")
    end
  end

  context "auth failures" do
    it "raises AuthError on 401" do
      stub_get_drawer(status: 401, body: "unauthorized")
      expect { described_class.new.get_drawer(context) }
        .to raise_error(MetaControlClient::Errors::AuthError, /401/)
    end

    it "raises AuthError on 403" do
      stub_get_drawer(status: 403, body: "forbidden")
      expect { described_class.new.get_drawer(context) }
        .to raise_error(MetaControlClient::Errors::AuthError, /403/)
    end
  end

  context "transport failures" do
    it "raises TransportError on 5xx" do
      stub_get_drawer(status: 503, body: "down")
      expect { described_class.new.get_drawer(context) }
        .to raise_error(MetaControlClient::Errors::TransportError, /503/)
    end

    it "raises TransportError on connection failure" do
      WebMock.stub_request(:post, "#{StubMetaControl::MC_URL}/api/v1/drawer")
             .to_raise(Faraday::ConnectionFailed.new("nope"))
      expect { described_class.new.get_drawer(context) }
        .to raise_error(MetaControlClient::Errors::TransportError, /ConnectionFailed/)
    end

    it "raises TransportError on timeout" do
      WebMock.stub_request(:post, "#{StubMetaControl::MC_URL}/api/v1/drawer")
             .to_timeout
      expect { described_class.new.get_drawer(context) }
        .to raise_error(MetaControlClient::Errors::TransportError)
    end
  end
end
