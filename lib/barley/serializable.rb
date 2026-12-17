# frozen_string_literal: true

module Barley
  # Makes a Model serializable
  #
  # * Allows setting a default model Serializer
  #
  # @example
  #   class Item < ApplicationRecord
  #     include Barley::Serializable
  #
  #    # optionally define the default serializer, otherwise defaults to ItemSerializer
  #    serializer MyCustomItemSerializer
  #   end
  #
  #   #> Item.new.as_json
  module Serializable
    extend ActiveSupport::Concern

    class_methods do
      # @example
      #   serializer ItemSerializer
      #
      # @deprecated The `cache` option only applies to the `serializer` instance method: `as_json` and the
      #   associations ignore it. Pass `cache:` to `as_json`, or to the serializer, instead.
      #
      # @param klass [Class] the serializer class
      # @param cache [Boolean, Hash<Symbol, ActiveSupport::Duration>] whether to cache the result, or a hash with options for the cache
      def serializer(klass, cache: false)
        if cache
          Barley.deprecator.warn(
            "The cache option of `serializer` only applies to the model's `serializer` method: `as_json` ignores it. " \
            "Pass `cache:` to `as_json`, or to the serializer, instead."
          )
        end

        # We need to silence the warnings because we are defining a method with the same name as the parameter
        # This avoids :
        # - warning: method redefined; discarding old serializer
        # - warning: previous definition of serializer was here
        Kernel.silence_warnings do
          define_method(:serializer) do
            klass.new(self, cache: cache)
          end
        end
      end
    end

    included do
      begin
        serializer "#{self}Serializer".constantize
      rescue NameError
        raise Barley::Error, "Could not find serializer for #{self}. Please define a #{self}Serializer class."
      end

      # Serializes the model
      #
      # @note this method does not support the Rails `include` option, because the Barley serializer
      #   should be the only place where the attributes are defined. `only` and `except` filter the keys of the
      #   resulting hash (the keys inside the root key with `root: true`).
      # @note the deprecated cache option of the model's `serializer` declaration is not used here: pass `cache:` to cache the result.
      #
      # @option options [Class] :serializer the serializer to use
      # @option options [Boolean, Hash<Symbol, ActiveSupport::Duration>] :cache whether to cache the result, or a hash with options for the cache
      # @option options [Boolean] :root whether to include the root key
      # @option options [Array<Symbol>] :only the keys to keep
      # @option options [Array<Symbol>] :except the keys to remove
      #
      # @return [Hash] the serialized attributes
      def as_json(options = nil)
        options ||= {}
        serializer = options[:serializer] || self.serializer.class
        cache = options[:cache] || false
        root = options[:root] || false
        filters = {only: options[:only], except: options[:except]}
        hash = serializer.new(self, cache: cache, root: root).serializable_hash
        if root
          # only and except apply to the attributes inside the root key
          hash.transform_values { |attributes| attributes.as_json(filters) }.as_json
        else
          hash.as_json(filters)
        end
      end
    end
  end
end
