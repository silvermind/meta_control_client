# frozen_string_literal: true

# Webmock helpers for stubbing the Meta Control HTTP surface.
# Use these in specs instead of calling WebMock.stub_request directly.
module StubMetaControl
  MC_URL = "https://meta-control.example"

  def configure_client!(overrides = {})
    MetaControlClient.configure do |c|
      c.api_key  = "mc_dev_" + ("a" * 48)
      c.app_slug = "my-app"
      c.mc_url   = MC_URL
      c.environment = "development"
      c.async_delivery = false
      overrides.each { |k, v| c.public_send("#{k}=", v) }
    end
  end

  def stub_post_feedbacks(status: 201, response_body: { id: 123, status: "open", admin_url: "#{MC_URL}/admin/feedbacks/123" })
    WebMock.stub_request(:post, "#{MC_URL}/api/v1/feedbacks")
           .to_return(
             status:  status,
             headers: { "Content-Type" => "application/json" },
             body:    response_body.is_a?(String) ? response_body : JSON.dump(response_body)
           )
  end

  def stub_get_drawer(status: 200, body: "<div class='mc-drawer-section'>stub</div>")
    WebMock.stub_request(:post, "#{MC_URL}/api/v1/drawer")
           .to_return(status: status, headers: { "Content-Type" => "text/html" }, body: body)
  end

  def stub_get_health(status: 200, body: { status: "ok", schema: "mc.context/v1" })
    WebMock.stub_request(:get, "#{MC_URL}/api/v1/health")
           .to_return(status: status, headers: { "Content-Type" => "application/json" }, body: JSON.dump(body))
  end
end

RSpec.configure do |config|
  config.include StubMetaControl
end
