# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include MetaControlClient::Context
  helper MetaControlClient::Helpers
end
