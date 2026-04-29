# frozen_string_literal: true

require "webmock/rspec"

# NOTE: we deliberately do NOT `require "meta_control_client"` here.
# - For lib-only specs that don't need Rails, each spec requires the
#   gem itself (so the engine load is skipped — Rails is absent).
# - For Rails-aware specs (request, system), spec/rails_helper.rb loads
#   Rails first, *then* the gem, so engine.rb requires cleanly.
# Locking the require at this level (before Rails is loaded) would
# permanently skip the engine via Ruby's idempotent require.

Dir[File.expand_path("support/**/*.rb", __dir__)].each { |f| require f }

RSpec.configure do |config|
  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.before(:each) do
    MetaControlClient.reset! if defined?(MetaControlClient)
  end

  config.order = :random
  Kernel.srand(config.seed)

  WebMock.disable_net_connect!(allow_localhost: false)
end
