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
        say "\nMeta Control Client — finish wiring it up:", :green
        say ""
        say "  1. Set env vars (e.g. in .env or your secrets manager):"
        say "       MC_API_KEY=mc_<env>_<hex>"
        say "       MC_URL=https://your-meta-control-server.example"
        say ""
        say "  2. Mount the engine in config/routes.rb:"
        say "       mount MetaControlClient::Engine, at: '/meta_control'"
        say ""
        say "  3. Include the route-context concern in app/controllers/application_controller.rb:"
        say "       include MetaControlClient::Context"
        say ""
        say "  4. Render the drawer in your layout (e.g. app/views/layouts/application.html.erb),"
        say "     just before </body>:"
        say "       <%= meta_control_drawer %>"
        say ""
        say "Drawer body content is fetched from the configured Meta Control server on open."
        say "CSS and JS are inlined into the shell — no asset-pipeline wiring needed."
      end
    end
  end
end
