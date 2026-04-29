# frozen_string_literal: true

MetaControlClient::Engine.routes.draw do
  get  "drawer",    to: "drawer#show",      as: :drawer
  post "feedbacks", to: "feedbacks#create", as: :feedbacks
end
