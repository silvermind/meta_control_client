# frozen_string_literal: true

class OrdersController < ApplicationController
  def show
    @order_id = params[:id]
  end
end
