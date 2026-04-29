# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include MetaControlClient::Context
  helper MetaControlClient::Helpers

  helper_method :meta_control_context
end
