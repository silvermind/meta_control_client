# frozen_string_literal: true

require_relative "lib/meta_control_client/version"

Gem::Specification.new do |spec|
  spec.name        = "meta_control_client"
  spec.version     = MetaControlClient::VERSION
  spec.authors     = ["Meta Control contributors"]
  spec.email       = ["noreply@example.com"]

  spec.summary     = "Rails client for the Meta Control server."
  spec.description = "Drop-in Rails engine that integrates a host app with " \
                     "a Meta Control server: server-rendered offcanvas drawer, " \
                     "contextual user stories, anonymous feedback channel."
  spec.homepage    = "https://github.com/example/meta_control_client"
  spec.license     = "MIT"

  spec.required_ruby_version = ">= 3.0"

  spec.metadata["homepage_uri"]    = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"]   = "#{spec.homepage}/blob/master/CHANGELOG.md"

  spec.files = Dir[
    "lib/**/*",
    "app/**/*",
    "config/**/*",
    "README.md",
    "LICENSE",
    "CHANGELOG.md"
  ]
  spec.require_paths = ["lib"]

  spec.add_dependency "faraday",       ">= 2.0"
  spec.add_dependency "railties",      ">= 7.0"
  spec.add_dependency "activesupport", ">= 7.0"
  spec.add_dependency "activejob",     ">= 7.0"

  spec.add_development_dependency "rake",         "~> 13.0"
  spec.add_development_dependency "rspec",        "~> 3.13"
  spec.add_development_dependency "rspec-rails",  "~> 7.0"
  spec.add_development_dependency "webmock",      "~> 3.20"
  spec.add_development_dependency "sqlite3",      "~> 2.0"
end
