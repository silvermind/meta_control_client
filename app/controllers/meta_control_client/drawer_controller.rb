# frozen_string_literal: true

module MetaControlClient
  class DrawerController < ApplicationController
    def show
      ctx  = context_payload
      html = MetaControlClient::Client.new.get_drawer(ctx)
      render html: html.html_safe, layout: false
    rescue MetaControlClient::Errors::Error => e
      MetaControlClient.config.logger.warn("[MC] drawer fetch failed: #{e.class}: #{e.message}")
      render partial: "meta_control_client/drawer/fallback", layout: false
    end
  end
end
