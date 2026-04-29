# frozen_string_literal: true

require "rails_helper"

RSpec.describe "GET /meta_control/drawer", type: :request do
  let(:host_params) do
    { host_path: "/orders/42", host_controller_path: "orders", host_action: "show" }
  end

  before { configure_client! }

  context "when MC returns the fragment" do
    let!(:stub) { stub_get_drawer(body: "<div class='mc-drawer-section' data-stub='hi'>stub</div>") }

    it "returns 200 with the MC fragment as the body" do
      get "/meta_control/drawer", params: host_params

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("data-stub='hi'")
    end

    it "passes the host's route info into the context payload" do
      get "/meta_control/drawer", params: host_params

      expect(WebMock).to have_requested(:post, "#{StubMetaControl::MC_URL}/api/v1/drawer")
        .with { |req|
          ctx = JSON.parse(req.body).fetch("context")
          ctx["app_slug"] == "my-app" &&
            ctx["request"]["controller"] == "orders" &&
            ctx["request"]["action"] == "show" &&
            ctx["request"]["path"] == "/orders/42"
        }
    end

    it "computes namespace from a nested controller path" do
      get "/meta_control/drawer",
          params: host_params.merge(host_controller_path: "admin/orders")

      expect(WebMock).to have_requested(:post, "#{StubMetaControl::MC_URL}/api/v1/drawer")
        .with { |req|
          ctx = JSON.parse(req.body).fetch("context")
          ctx["request"]["namespace"] == "admin" &&
            ctx["request"]["controller"] == "admin/orders"
        }
    end
  end

  context "when MC is unreachable" do
    before do
      WebMock.stub_request(:post, "#{StubMetaControl::MC_URL}/api/v1/drawer").to_timeout
    end

    it "renders the fallback partial with a feedback form" do
      get "/meta_control/drawer", params: host_params

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('data-mc-fallback="true"')
      expect(response.body).to include("Meta Control is temporarily unreachable")
      expect(response.body).to include('action="/meta_control/feedbacks"')
    end
  end

  context "when MC returns 401" do
    before { stub_get_drawer(status: 401, body: "unauthorized") }

    it "still falls back gracefully (the user shouldn't see a 500)" do
      get "/meta_control/drawer", params: host_params

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('data-mc-fallback="true"')
    end
  end
end
