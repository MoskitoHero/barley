require "barley/version"
require "barley/railtie"
require "barley/configuration"
require "dry-types"

module Barley
  mattr_accessor :config

  self.config = Configuration.new

  def self.configure
    yield(config)
  end

  autoload :Error, "barley/error"
  autoload :InvalidAttributeError, "barley/error"
  autoload :Serializable, "barley/serializable"
  autoload :Serializer, "barley/serializer"
end
