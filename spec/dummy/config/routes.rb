# frozen_string_literal: true

Rails.application.routes.draw do
  mount MetaControlClient::Engine, at: "/meta_control"

  resources :orders, only: [:show]
  root to: "orders#show", defaults: { id: 1 }
end
