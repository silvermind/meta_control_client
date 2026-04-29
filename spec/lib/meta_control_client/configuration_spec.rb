# frozen_string_literal: true

require "spec_helper"
require "meta_control_client"

RSpec.describe MetaControlClient::Configuration do
  describe "#validate!" do
    let(:valid_token) { "mc_dev_" + ("a" * 48) }

    def build(**overrides)
      cfg = described_class.new
      cfg.api_key  = overrides.fetch(:api_key,  valid_token)
      cfg.app_slug = overrides.fetch(:app_slug, "my-app")
      cfg.mc_url   = overrides.fetch(:mc_url,   "https://meta-control.example")
      cfg
    end

    it "accepts a complete configuration" do
      expect { build.validate! }.not_to raise_error
    end

    it "rejects a missing api_key" do
      expect { build(api_key: nil).validate! }
        .to raise_error(MetaControlClient::Errors::ConfigurationError, /api_key required/)
    end

    it "rejects a missing app_slug" do
      expect { build(app_slug: "  ").validate! }
        .to raise_error(MetaControlClient::Errors::ConfigurationError, /app_slug required/)
    end

    it "rejects a missing mc_url" do
      expect { build(mc_url: nil).validate! }
        .to raise_error(MetaControlClient::Errors::ConfigurationError, /mc_url required/)
    end

    it "rejects a malformed token" do
      expect { build(api_key: "secret-123").validate! }
        .to raise_error(MetaControlClient::Errors::ConfigurationError, /mc_<env>_<hex>/)
    end
  end

  describe "#environment=" do
    it "coerces to a plain String (defends against ActiveSupport::EnvironmentInquirer)" do
      env_inquirer = Class.new(String) { def production?; self == "production"; end }.new("development")
      cfg = described_class.new
      cfg.environment = env_inquirer

      expect(cfg.environment.class).to eq(String)
      expect(cfg.environment).to eq("development")
    end

    it "preserves nil" do
      cfg = described_class.new
      cfg.environment = nil
      expect(cfg.environment).to be_nil
    end
  end

  describe "#inspect" do
    it "redacts the api_key" do
      cfg = described_class.new
      cfg.api_key  = "mc_prod_deadbeef0123456789abcdef"
      cfg.app_slug = "my-app"
      cfg.mc_url   = "https://meta-control.example"
      expect(cfg.inspect).to include("mc_prod_***")
      expect(cfg.inspect).not_to include("deadbeef")
    end
  end
end
