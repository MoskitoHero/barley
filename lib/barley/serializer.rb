# frozen_string_literal: true

module Barley
  class Serializer
    EMPTY_ARRAY = [].freeze
    EMPTY_HASH = {}.freeze
    # Struct classes of the contexts, by ordered keys, so with_context builds each class once
    CONTEXT_CLASSES = Concurrent::Map.new

    attr_accessor :object, :context

    class << self
      attr_accessor :defined_attributes

      # Defines attributes for the serializer
      #
      # Accepts either a list of symbols or a hash of symbols and Dry::Types, or a mix of both
      #
      # @example only symbols
      #   attributes :id, :name, :email
      #   # => {id: 1234, name: "John Doe", email: "john.doe@example"}
      #
      # @example with types
      #   attributes id: Types::Strict::Integer, name: Types::Strict::String, email: Types::Strict::String
      #   # => {id: 1234, name: "John Doe", email: "john.doe@example"}
      #
      # @example with types and symbols
      #   attributes :id, name: Types::Strict::String, email: Types::Strict::String
      #   # => {id: 1234, name: "John Doe", email: "john.doe@example"}
      #
      # @see Serializer#attribute
      #
      # @param keys [Hash<Symbol, Dry::Types>, Array<Symbol>] mix of symbols and hashes of symbols and Dry::Types
      def attributes(*keys)
        keys.each do |key|
          if key.is_a?(Hash)
            key.each { |name, type| attribute(name, type: type) }
          else
            attribute(key)
          end
        end
      end

      # Defines a single attribute for the serializer
      #
      # Type checking is done with Dry::Types. If a type is not provided, the value is returned as is.
      # Dry::Types can be used to coerce the value to the desired type and to check constraints.
      # An attribute whose value is `nil` is left out of the hash.
      #
      # @see https://dry-rb.org/gems/dry-types/main/
      #
      # @example simple attribute
      #   attribute :id
      #   # => {id: 1234}
      #
      # @example attribute with a different key name
      #   attribute :name, key_name: :full_name
      #   # => {full_name: "John Doe"}
      #
      # @example attribute with a type
      #   attribute :email, type: Types::Strict::String
      #   # => {email: "john.doe@example"}
      #
      # @example attribute with a type and a block
      #   attribute :email, type: Types::Strict::String do
      #     object.email.upcase
      #   end
      #   # => {email: "JOHN.DOE@EXAMPLE"}
      #
      # @param key [Symbol] the attribute name
      # @param key_name [Symbol] the key name in the hash
      # @param type [Dry::Types] the type to use, or coerce the value to
      # @param block [Proc] a block to use to compute the value
      # @raise [Barley::InvalidAttributeError] if the value does not match the type - when a type is provided
      def attribute(key, key_name: nil, type: nil, &block)
        key_name ||= key

        if type
          define_method(key_name) do
            value = block ? instance_eval(&block) : object.send(key)

            unless type.valid?(value)
              raise Barley::InvalidAttributeError,
                "Invalid value type found for attribute #{key_name}::#{type.name}: #{value}::#{value.class}"
            end

            type[value]
          end
        elsif block.nil?
          define_method(key_name) { object.send(key) }
        elsif block.parameters.empty?
          # A block without parameters becomes the method itself: no instance_eval (and no proc rebinding) per call
          define_method(key_name, &block)
        else
          # instance_eval yields the serializer to a block that takes a parameter, even an optional one
          define_method(key_name) { instance_eval(&block) }
        end

        add_key(key_name)
      end

      # Defines a single association for the serializer
      #
      # @example using the default serializer of the associated model
      #   one :group
      #   # => {group: {id: 1234, name: "Group 1"}}
      #
      # @example using a custom serializer
      #   one :group, serializer: MyCustomGroupSerializer
      #   # => {group: {id: 1234, name: "Group 1"}}
      #
      # @example using a block with an inline serializer definition
      #   one :group do
      #     attributes :id, :name
      #   end
      #   # => {group: {id: 1234, name: "Group 1"}}
      #
      # @example using a different key name
      #   one :group, key_name: :my_group
      #   # => {my_group: {id: 1234, name: "Group 1"}}
      #
      # @example using cache
      #   one :group, cache: true
      #   # => {group: {id: 1234, name: "Group 1"}}
      #
      # @example using cache and expires_in
      #   one :group, cache: {expires_in: 1.hour}
      #   # => {group: {id: 1234, name: "Group 1"}}
      #
      # @note A `nil` association gives `{}`.
      #
      # @param key [Symbol] the association name
      # @param key_name [Symbol] the key name in the hash
      # @param serializer [Class] the serializer to use
      # @param cache [Boolean, Hash<Symbol, ActiveSupport::Duration>] whether to cache the result, or a hash with options for the cache
      # @param block [Proc] a block to use to define the serializer inline
      def one(key, key_name: nil, serializer: nil, cache: false, &block)
        key_name ||= key
        resolved_serializer = serializer || inline_serializer(block, key_name)

        define_method(key_name) do
          element = object.send(key)
          return EMPTY_HASH if element.nil?

          el_serializer = resolved_serializer || element.serializer.class

          el_serializer.new(element, cache: cache, context: @context).serializable_hash
        end
        add_key(key_name)
      end

      # Defines a collection association for the serializer
      #
      # @example using the default serializer of the associated model
      #   many :groups
      #   # => {groups: [{id: 1234, name: "Group 1"}, {id: 5678, name: "Group 2"}]}
      #
      # @example using a custom serializer
      #   many :groups, serializer: MyCustomGroupSerializer
      #   # => {groups: [{id: 1234, name: "Group 1"}, {id: 5678, name: "Group 2"}]}
      #
      # @example using a block with an inline serializer definition
      #   many :groups do
      #     attributes :id, :name
      #   end
      #   # => {groups: [{id: 1234, name: "Group 1"}, {id: 5678, name: "Group 2"}]}
      #
      # @example using a different key name
      #   many :groups, key_name: :my_groups
      #   # => {my_groups: [{id: 1234, name: "Group 1"}, {id: 5678, name: "Group 2"}]}
      #
      # @example using cache
      #   many :groups, cache: true
      #   # => {groups: [{id: 1234, name: "Group 1"}, {id: 5678, name: "Group 2"}]}
      #
      # @example using cache and expires_in
      #   many :groups, cache: {expires_in: 1.hour}
      #   # => {groups: [{id: 1234, name: "Group 1"}, {id: 5678, name: "Group 2"}]}
      #
      # @example using a named scope
      #   many :groups, scope: :active # given the scope `active` is defined in the Group model
      #   # => {groups: [{id: 5678, name: "Group 2"}]}
      #
      # @example using a lambda scope
      #   many :groups, scope: -> { order(id: :asc).limit(1) }
      #   # => {groups: [{id: 1234, name: "Group 1"}]}
      #
      # @example using a lambda scope that reads the context
      #   many :groups, scope: ->(context) { where(language: context.language) }
      #
      # @note An empty collection gives `[]`. Each element gets a serializer of its own.
      #   With `cache`, the elements are read and written in the store in bulk; nothing is cached when a context is set.
      #
      # @param key [Symbol] the association name
      # @param key_name [Symbol] the key name in the hash
      # @param serializer [Class] the serializer to use
      # @param cache [Boolean, Hash<Symbol, ActiveSupport::Duration>] whether to cache the result, or a hash with options for the cache
      # @param scope [Symbol, Proc] a named scope of the associated model, or a lambda run on the elements (it receives the context when it takes one argument)
      # @param block [Proc] a block to use to define the serializer inline
      def many(key, key_name: nil, serializer: nil, cache: false, scope: nil, &block)
        key_name ||= key
        resolved_serializer = serializer || inline_serializer(block, key_name)

        define_method(key_name) do
          elements = object.send(key)
          return EMPTY_ARRAY if elements.nil? || elements.empty?

          if scope
            elements = if scope.is_a?(Symbol)
              elements.send(scope)
            else
              (if scope.arity == 1
                 elements.instance_exec(@context, &scope)
               else
                 elements.instance_exec(&scope)
               end)
            end
          end
          return EMPTY_ARRAY if elements.empty?

          serialize_collection(elements, resolved_serializer, cache)
        end
        add_key(key_name)
      end

      # Tells the cache entries of this serializer from those of another serializer for the same object
      #
      # It is the class name. An inline serializer takes the namespace of its parent and its association key,
      # at any depth. An anonymous serializer is unique to the process, so it never shares an entry.
      #
      # @api private
      # @return [String]
      def cache_namespace
        if @cache_parent
          "#{@cache_parent.cache_namespace}/#{@cache_key_name}"
        else
          name || "anonymous#{object_id}"
        end
      end

      # Builds the cache key of an object
      #
      # @api private
      # @param object [Object] the object to serialize
      # @param serializer_class [Class] the serializer used for the object
      # @return [String] the cache key
      def cache_key_for(object, serializer_class = self)
        if object.respond_to?(:updated_at) && object.updated_at.present?
          "#{serializer_class.cache_namespace}/#{object.class.name&.underscore}/#{object.id}/#{object.updated_at&.to_i}/barley_cache/"
        else
          "#{serializer_class.cache_namespace}/#{object.class.name&.underscore}/#{object.id}/barley_cache/"
        end
      end

      private

      # @api private
      def add_key(key_name)
        (self.defined_attributes ||= []) << key_name
        define_serializable_hash
      end

      # Generates `_serializable_hash` as straight-line code, one line per key, instead of looping over
      # the keys and calling `send` for each of them. Keys that are not plain method names use `__send__`.
      #
      # @api private
      def define_serializable_hash
        lines = defined_attributes.map do |key|
          # An explicit receiver, so that a key named like a local variable or a keyword is still a method call
          call = key.match?(/\A[a-z_][a-zA-Z0-9_]*[?!]?\z/) ? "self.#{key}" : "__send__(#{key.inspect})"
          "value = #{call}\n  hash[#{key.inspect}] = value unless value.nil?"
        end

        remove_method(:_serializable_hash) if private_method_defined?(:_serializable_hash, false)

        class_eval <<~RUBY, __FILE__, __LINE__ + 1
          private def _serializable_hash
            hash = {}
            #{lines.join("\n  ")}
            hash
          end
        RUBY
      end

      # Builds an anonymous serializer class from the block given to `one` or `many`
      #
      # @api private
      # @param block [Proc, nil] the block defining the serializer
      # @param key_name [Symbol] the key of the association, which names the serializer in the cache
      # @return [Class, nil] the serializer class, or nil when there is no block
      def inline_serializer(block, key_name)
        return unless block

        parent = self
        Class.new(Barley::Serializer) do
          @cache_parent = parent
          @cache_key_name = key_name
          instance_eval(&block)
        end
      end
    end

    # @example with cache
    #   Barley::Serializer.new(object, cache: true)
    #
    # @example with cache and expires_in
    #   Barley::Serializer.new(object, cache: {expires_in: 1.hour})
    #
    # @param object [Object] the object to serialize
    # @param cache [Boolean, Hash<Symbol, ActiveSupport::Duration>] a boolean to cache the result, or a hash with options for the cache
    # @param root [Boolean] whether to include the root key in the hash
    # @param context [Object] an optional context object to pass additional data to the serializer
    def initialize(object, cache: false, root: false, context: nil)
      @object = object
      @context = context
      # Only the options that are set get an instance variable (an unset one reads as nil):
      # a smaller object, which matters as `many` builds one per element
      @root = root if root
      if cache.is_a?(Hash)
        @cache = true
        @expires_in = cache[:expires_in]
      elsif cache
        @cache = cache
      end
    end

    # Serializes the object
    #
    # @return [Hash] the serializable hash
    def serializable_hash
      # The cached value never includes the root key, so rooted and flat results can share it
      hash = if @cache && cacheable?(object)
        Barley.config.cache_store.fetch(cache_base_key, **(@expires_in ? {expires_in: @expires_in} : EMPTY_HASH)) do
          _serializable_hash
        end
      else
        _serializable_hash
      end

      @root ? {root_key => hash} : hash
    end

    # Clears the cache for the object
    #
    # @param key [String] the cache key
    #
    # @return [Boolean] whether the cache was cleared
    def clear_cache(key: cache_base_key)
      Barley.config.cache_store.delete(key)
    end

    # Sets the context object for the serializer
    #
    # The context object is a Struct built from the given arguments (its class is shared by every call with the same keys, in the same order).
    # It can be used to pass additional data to the serializer. The context object is accessible in the serializer with the `context` attribute.
    # @example
    #   serializer.with_context(current_user: current_user, locale: I18n.locale)
    #   # => #<Barley::Serializer:0x00007f8f3b8b3e08 @object=#<Product id: 1, name: "Product 1">, @context=#<struct current_user=1, locale=:en>>
    #   # In the serializer:
    #   attribute :name do
    #     "#{object.name[context.locale]}" # Will use the locale from the context
    #   end
    # @param args [Hash] the context object attributes
    # @return [Barley::Serializer] the serializer
    def with_context(**args)
      keys = args.keys
      @context = CONTEXT_CLASSES.compute_if_absent(keys) { Struct.new(*keys) }.new(*args.values)

      self
    end

    private

    # @api private
    #
    # @return [String] the cache key
    def cache_base_key
      self.class.cache_key_for(object)
    end

    # Whether the result for a target can be cached: not under a context, which the cache key ignores,
    # and only for an object with an id, or unsaved ones would all share one entry
    #
    # @api private
    def cacheable?(target)
      @context.nil? && target.respond_to?(:id) && !target.id.nil?
    end

    # Serializes the elements of a `many` association
    #
    # Each element gets its own serializer instance, so memoized state never leaks between elements.
    #
    # @api private
    # @param elements [Enumerable] the associated objects
    # @param resolved_serializer [Class, nil] the serializer given to `many`, if any
    # @param cache [Boolean, Hash<Symbol, ActiveSupport::Duration>] the cache option of `many`
    # @return [Array<Hash>] the serialized elements, without the empty ones
    def serialize_collection(elements, resolved_serializer, cache)
      return serialize_cached_collection(elements, resolved_serializer, cache) if cache && @context.nil?

      result = []
      elements.each do |element|
        serialized = serialize_element(element, resolved_serializer || element.serializer.class)

        next if serialized.nil? || (serialized.respond_to?(:empty?) && serialized.empty?)

        result << serialized
      end

      result
    end

    # Like `serialize_collection`, but reads and writes the elements that can be cached in one `fetch_multi`,
    # under the same keys as a serializer built for a single element
    #
    # @api private
    def serialize_cached_collection(elements, resolved_serializer, cache)
      expires_in = cache[:expires_in] if cache.is_a?(Hash)
      by_key = {}
      entries = elements.map do |element|
        element_serializer_class = resolved_serializer || element.serializer.class
        key = self.class.cache_key_for(element, element_serializer_class) if cacheable?(element)
        by_key[key] = [element, element_serializer_class] if key
        [element, element_serializer_class, key]
      end

      fetched = EMPTY_HASH
      unless by_key.empty?
        fetched = Barley.config.cache_store.fetch_multi(*by_key.keys, **(expires_in ? {expires_in: expires_in} : EMPTY_HASH)) do |key|
          serialize_element(*by_key[key])
        end
      end

      entries.filter_map do |element, element_serializer_class, key|
        serialized = key ? fetched[key] : serialize_element(element, element_serializer_class)
        next if serialized.nil? || (serialized.respond_to?(:empty?) && serialized.empty?)

        serialized
      end
    end

    # Serializes one element of a `many` association with a serializer of its own, so that instance state
    # (memoization) never leaks from one element to the next. The context is passed to the constructor
    # for a custom `initialize`, but only when there is one: a keyword allocates a Hash.
    #
    # @api private
    def serialize_element(element, serializer_class)
      serializer = if @context.nil?
        serializer_class.new(element)
      else
        serializer_class.new(element, context: @context)
      end

      serializer.send(:_serializable_hash) # Use send for private method
    end

    # Serializes the object
    #
    # @api private
    # @raise [Barley::Error] if no attribute or relation is defined in the serializer
    #
    # @return [Hash] the serializable hash
    def _serializable_hash
      attrs = self.class.defined_attributes
      raise Barley::Error, "No attribute or relation defined in the serializer" if attrs.nil?

      return EMPTY_HASH if attrs.empty?

      hash = {}
      attrs.each do |key|
        value = send(key)
        hash[key] = value unless value.nil?
      end

      hash
    end

    # @api private
    #
    # @return [Symbol] the root key, based on the class name
    def root_key
      object.class.name.underscore.to_sym
    end
  end
end
