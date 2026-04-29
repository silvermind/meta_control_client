# frozen_string_literal: true

ENV["RAILS_ENV"] ||= "test"

require_relative "dummy/config/environment"
require "rspec/rails"
require_relative "spec_helper"

# Rails 8 LazyRouteSet defers route loading; force it for request specs.
Rails.application.reload_routes_unless_loaded if Rails.application.respond_to?(:reload_routes_unless_loaded)

RSpec.configure do |config|
  config.infer_spec_type_from_file_location!
  config.fixture_paths = []
end
