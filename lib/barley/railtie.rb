require "rails/engine"
module Barley
  class Railtie < ::Rails::Railtie
    initializer "barley.deprecator" do |app|
      app.deprecators[:barley] = Barley.deprecator
    end
  end
end
