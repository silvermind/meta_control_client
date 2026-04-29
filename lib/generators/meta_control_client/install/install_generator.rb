# frozen_string_literal: true

require "rails/generators/base"

module MetaControlClient
  module Generators
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      desc "Drops a Meta Control Client initializer into the host app."

      def copy_initializer
        template "meta_control.rb.tt", "config/initializers/meta_control.rb"
      end

      def show_post_install
        say "\nNext: set MC_API_KEY and MC_URL in your env, then mount the engine in config/routes.rb:", :green
        say "  mount MetaControlClient::Engine, at: '/meta_control'"
      end
    end
  end
end
