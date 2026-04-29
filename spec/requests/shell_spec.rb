# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Offcanvas shell rendering in a host page", type: :request do
  before { configure_client! }

  it "injects the trigger and offcanvas markup into the host's layout" do
    get "/orders/42"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('data-mc-trigger="true"')
    expect(response.body).to include('data-mc-drawer="true"')
    expect(response.body).to include('data-mc-drawer-url="/meta_control/drawer"')
    # Context blob carries host route info for the JS to forward.
    expect(response.body).to match(/data-mc-context=".*orders.*"/)
  end

  it "is suppressed when the visible_to predicate returns false" do
    configure_client!(visible_to: ->(_ctrl) { false })

    get "/orders/42"

    expect(response.body).not_to include("data-mc-trigger")
    expect(response.body).not_to include("data-mc-drawer")
  end

  it "is suppressed when MetaControlClient is disabled" do
    configure_client!(enabled: false)

    get "/orders/42"

    expect(response.body).not_to include("data-mc-trigger")
  end
end
