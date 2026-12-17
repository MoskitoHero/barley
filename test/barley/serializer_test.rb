# frozen_string_literal: true

require "test_helper"

module Barley
  class SerializerTest < ActiveSupport::TestCase
    setup do
      @user = users(:one)
      Barley.configure do |config|
        config.cache_store = ActiveSupport::Cache::MemoryStore.new
      end
    end

    test "it serializes a model" do
      serializer = UserSerializer.new(@user)
      expected = {
        id: @user.id,
        email: @user.email,
        created_at: @user.created_at,
        updated_at: @user.updated_at,
        groups: @user.groups.map { |g| UserSerializer::GroupSerializer.new(g).serializable_hash },
        profile: UserSerializer::ProfileSerializer.new(@user.profile).serializable_hash
      }
      assert_equal(expected, serializer.serializable_hash)
    end

    test "it serializes a model with a custom serializer" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email
      end
      assert_equal({id: @user.id, email: @user.email}, serializer.new(@user).serializable_hash)
    end

    test "it serializes a model with a custom serializer and cache" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email
      end
      assert_equal({id: @user.id, email: @user.email}, serializer.new(@user, cache: true).serializable_hash)
    end

    test "it serializes with a custom attribute" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        attribute :note do
          "new note"
        end

        attribute :username do
          object.email.tr("@", "_")
        end

        attribute :created_at, key_name: :creation_date
      end
      expected = {
        id: @user.id,
        email: @user.email,
        note: "new note",
        username: @user.email.tr("@", "_"),
        creation_date: @user.created_at
      }
      assert_equal(expected, serializer.new(@user).serializable_hash)
    end

    test "it serializes with a block on associations" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        many :groups do
          attributes :id, :name
        end

        one :profile do
          attribute :id

          attribute :info do
            "#{object.name} (#{object.age})"
          end
        end
      end
      expected = {
        id: @user.id,
        email: @user.email,
        groups: @user.groups.map { |g| {id: g.id, name: g.name} },
        profile: {id: @user.profile.id, info: "#{@user.profile.name} (#{@user.profile.age})"}
      }
      assert_equal(expected, serializer.new(@user).serializable_hash)
    end

    test "it serializes with nested blocks on associations" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        many :groups do
          attributes :id, :name

          many :users do
            attributes :id, :email
          end
        end
      end
      expected = {
        id: @user.id,
        email: @user.email,
        groups: @user.groups.map do |g|
          {
            id: g.id,
            name: g.name,
            users: g.users.map { |u| {id: u.id, email: u.email} }
          }
        end
      }
      assert_equal(expected, serializer.new(@user).serializable_hash)
    end

    test "it raises an error when Serializer class has no attributes" do
      serializer = Class.new(Barley::Serializer) do
      end
      assert_raises Barley::Error do
        serializer.new(@user).serializable_hash
      end
    end

    test "it serializes with context" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        attribute :note do
          context.note
        end
      end
      expected = {
        id: @user.id,
        email: @user.email,
        note: "new note"
      }
      assert_equal(expected, serializer.new(@user).with_context(note: "new note").serializable_hash)
    end

    test "it serializes with a context object given to the initializer" do
      my_context = Struct.new(:note).new("new note")
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        attribute :note do
          context.note
        end
      end
      expected = {
        id: @user.id,
        email: @user.email,
        note: "new note"
      }
      assert_equal(expected, serializer.new(@user, context: my_context).serializable_hash)
    end

    test "it serializes a many association with a named scope" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        many :groups, scope: :active do
          attributes :id, :name
        end
      end
      expected = {
        id: @user.id,
        email: @user.email,
        groups: @user.groups.active.map { |g| {id: g.id, name: g.name} }
      }
      assert_equal(expected, serializer.new(@user).serializable_hash)
    end

    test "it serializes a many association with a lambda scope" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        many :groups, scope: -> { limit(1) } do
          attributes :id, :name
        end
      end
      expected = {
        id: @user.id,
        email: @user.email,
        groups: @user.groups.limit(1).map { |g| {id: g.id, name: g.name} }
      }
      assert_equal(expected, serializer.new(@user).serializable_hash)
    end

    test "it serializes an attribute with a coercible type" do
      serializer = Class.new(Barley::Serializer) do
        attribute :age, type: Types::Coercible::String
      end
      assert_equal({age: @user.profile.age.to_s}, serializer.new(@user.profile).serializable_hash)
    end

    test "it raises an InvalidAttributeError when an attribute is not coercible" do
      serializer = Class.new(Barley::Serializer) do
        attribute :age, type: Types::Coercible::Integer
      end
      object = Struct.new(:age).new("not an integer")
      assert_raises Barley::InvalidAttributeError do
        serializer.new(object).serializable_hash
      end
    end

    test "it gives a readable message to the InvalidAttributeError" do
      serializer = Class.new(Barley::Serializer) do
        attribute :age, type: Types::Coercible::Integer
      end
      object = Struct.new(:age).new({})
      begin
        serializer.new(object).serializable_hash
      rescue Barley::InvalidAttributeError => e
        assert_equal "Invalid value type found for attribute age::Integer: {}::Hash", e.message
      end
    end

    test "it raises an InvalidAttributeError when an attribute is not strictly typed" do
      serializer = Class.new(Barley::Serializer) do
        attribute :age, type: Types::Strict::Integer
      end
      object = Struct.new(:age).new(nil)
      assert_raises Barley::InvalidAttributeError do
        serializer.new(object).serializable_hash
      end
    end

    test "serializes with a custom attribute and type" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        attribute :age, type: Types::Coercible::Integer do
          object.profile.age
        end
      end
      expected = {
        id: @user.id,
        email: @user.email,
        age: @user.profile.age
      }
      assert_equal(expected, serializer.new(@user).serializable_hash)
    end

    test "serializes with a custom attribute and invalid type" do
      serializer = Class.new(Barley::Serializer) do
        attribute :age, type: Types::Strict::Integer do
          "invalid age"
        end
      end
      assert_raises Barley::InvalidAttributeError do
        serializer.new(@user).serializable_hash
      end
    end

    test "serializes with a custom association and cache" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        one :profile, cache: true do
          attributes :id, :name
        end
      end
      expected = {
        id: @user.id,
        email: @user.email,
        profile: {
          id: @user.profile.id,
          name: @user.profile.name
        }
      }
      assert_equal(expected, serializer.new(@user).serializable_hash)
    end

    test "serializes with a custom association and invalid cache" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        one :profile, cache: {expires_in: -21.years} do
          attributes :id, :name
        end
      end
      assert_raises ArgumentError do
        serializer.new(@user).serializable_hash
      end
    end

    test "serializes with a nested association and scope" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        many :groups, scope: :active do
          attributes :id, :name

          many :users do
            attributes :id, :email
          end
        end
      end
      expected = {
        id: @user.id,
        email: @user.email,
        groups: @user.groups.active.map do |g|
          {
            id: g.id,
            name: g.name,
            users: g.users.map { |u| {id: u.id, email: u.email} }
          }
        end
      }
      assert_equal(expected, serializer.new(@user).serializable_hash)
    end

    test "serializes with a nested association and lambda scope" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        many :groups, scope: -> { limit(1) } do
          attributes :id, :name

          many :users do
            attributes :id, :email
          end
        end
      end
      expected = {
        id: @user.id,
        email: @user.email,
        groups: @user.groups.limit(1).map do |g|
          {
            id: g.id,
            name: g.name,
            users: g.users.map { |u| {id: u.id, email: u.email} }
          }
        end
      }
      assert_equal(expected, serializer.new(@user).serializable_hash)
    end

    test "serializes with context passed to a scope" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email

        many :groups, scope: ->(ctx) { limit(ctx.limit) } do
          attributes :id, :name
        end
      end
      context = Struct.new(:limit).new(1)
      expected = {
        id: @user.id,
        email: @user.email,
        groups: @user.groups.limit(1).map do |g|
          {
            id: g.id,
            name: g.name
          }
        end
      }
      assert_equal(expected, serializer.new(@user, context: context).serializable_hash)
    end

    test "many caches each element under the key of a serializer built for it" do
      group_serializer = Class.new(Barley::Serializer) { attributes :id, :name }
      serializer = Class.new(Barley::Serializer) do
        attributes :id

        many :groups, serializer: group_serializer, cache: {expires_in: 1.hour}
      end
      expected = @user.groups.map { |g| {id: g.id, name: g.name} }
      assert_not_empty expected

      assert_equal(expected, serializer.new(@user).serializable_hash[:groups])

      group = @user.groups.first
      key = group_serializer.cache_key_for(group)
      assert_equal key, group_serializer.new(group, cache: true).send(:cache_base_key)
      assert_equal({id: group.id, name: group.name}, Barley.config.cache_store.read(key))

      Barley.config.cache_store.write(key, {id: group.id, name: "cached"})
      assert_equal "cached", serializer.new(@user).serializable_hash[:groups].first[:name]
    end

    test "two serializers never share the cache entry of an object" do
      group = @user.groups.first
      wide = Class.new(Barley::Serializer) { attributes :id, :name }
      narrow = Class.new(Barley::Serializer) { attributes :id }
      wide_parent = Class.new(Barley::Serializer) { many :groups, serializer: wide, cache: true }
      narrow_parent = Class.new(Barley::Serializer) { many :groups, serializer: narrow, cache: true }

      assert_equal({id: group.id, name: group.name}, wide.new(group, cache: true).serializable_hash)
      assert_equal({id: group.id}, narrow.new(group, cache: true).serializable_hash)

      Barley.config.cache_store.clear
      wide_parent.new(@user).serializable_hash
      assert(narrow_parent.new(@user).serializable_hash[:groups].all? { |g| g.keys == [:id] })
    end

    test "two inline serializers of the same association never share the cache entry of an object" do
      wide = Class.new(Barley::Serializer) { many(:groups, cache: true) { attributes :id, :name } }
      narrow = Class.new(Barley::Serializer) { many(:groups, cache: true) { attributes :id } }

      wide.new(@user).serializable_hash

      assert(narrow.new(@user).serializable_hash[:groups].all? { |g| g.keys == [:id] })
    end

    test "attributes named like local variables or keywords are method calls" do
      serializer = Class.new(Barley::Serializer) do
        attribute(:value) { 42 }
        attribute(:hash) { "digest" }
        attribute(:name, key_name: :end) { "last" }
        attribute(:id, key_name: :class)
      end
      serializer.new(@user).serializable_hash.then do |result|
        assert_equal({value: 42, hash: "digest", end: "last", class: @user.id}, result)
      end
    end

    test "with_context shares the Struct class for the same keys without sharing values" do
      a = Barley::Serializer.new(@user).with_context(x: 1, y: 2).context
      b = Barley::Serializer.new(@user).with_context(x: 3, y: 4).context
      swapped = Barley::Serializer.new(@user).with_context(y: 5, x: 6).context

      assert_same a.class, b.class
      assert_not_same a.class, swapped.class
      assert_equal [1, 2, 3, 4], [a.x, a.y, b.x, b.y]
      assert_equal [6, 5], [swapped.x, swapped.y]
    end

    test "a cached many never serves the values of another context" do
      serializer = Class.new(Barley::Serializer) do
        many(:groups, cache: true) { attribute(:viewer) { context.viewer } }
      end

      alice = serializer.new(@user).with_context(viewer: "alice").serializable_hash
      bob = serializer.new(@user).with_context(viewer: "bob").serializable_hash

      assert_equal ["alice"], alice[:groups].map { |g| g[:viewer] }.uniq
      assert_equal ["bob"], bob[:groups].map { |g| g[:viewer] }.uniq
    end

    test "a cached serializer never serves the values of another context" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id
        attribute(:viewer) { context.viewer }
      end

      assert_equal "alice", serializer.new(@user, cache: true).with_context(viewer: "alice").serializable_hash[:viewer]
      assert_equal "bob", serializer.new(@user, cache: true).with_context(viewer: "bob").serializable_hash[:viewer]
    end

    test "a cached many does not collapse unsaved records" do
      holder = Struct.new(:groups)
      serializer = Class.new(Barley::Serializer) { many(:groups, cache: true) { attributes :name } }
      groups = %w[one two three].map { |name| Group.new(name: name) }

      assert_equal %w[one two three], serializer.new(holder.new(groups)).serializable_hash[:groups].map { |g| g[:name] }
    end

    test "a cached many accepts objects without an id" do
      holder = Struct.new(:items)
      item = Struct.new(:name)
      serializer = Class.new(Barley::Serializer) { many(:items, cache: true) { attributes :name } }

      result = serializer.new(holder.new([item.new("a"), item.new("b")])).serializable_hash

      assert_equal [{name: "a"}, {name: "b"}], result[:items]
    end

    test "cached entries follow the expiry of the store when none is given" do
      Barley.config.cache_store = ActiveSupport::Cache::MemoryStore.new(expires_in: 60)
      group_serializer = Class.new(Barley::Serializer) { attributes :id }
      serializer = Class.new(Barley::Serializer) { many :groups, serializer: group_serializer, cache: true }
      serializer.new(@user).serializable_hash

      key = group_serializer.cache_key_for(@user.groups.first)
      assert_not_nil Barley.config.cache_store.instance_variable_get(:@data)[key].expires_at
    end

    test "a nested serializer never carries instance state to the next record" do
      child = Struct.new(:name)
      parent = Struct.new(:child)
      root = Struct.new(:parents)
      serializer = Class.new(Barley::Serializer) do
        many :parents do
          one :child do
            attribute(:upper) { @upper ||= object.name.upcase }
          end
        end
      end
      tree = root.new([parent.new(child.new("Alice")), parent.new(child.new("Bob"))])

      assert_equal %w[ALICE BOB], serializer.new(tree).serializable_hash[:parents].map { |p| p[:child][:upper] }
    end

    test "many never carries the memoized state of a serializer from one element to the next" do
      item = Struct.new(:name)
      root = Struct.new(:items)
      serializer = Class.new(Barley::Serializer) do
        many :items do
          attribute(:upper) { @upper ||= object.name.upcase }
        end
      end
      tree = root.new([item.new("Alice"), item.new("Bob")])

      assert_equal %w[ALICE BOB], serializer.new(tree).serializable_hash[:items].map { |i| i[:upper] }
    end

    test "many gives the context to the initializer of its element serializers" do
      holder = Struct.new(:items)
      item = Struct.new(:name)
      element_serializer = Class.new(Barley::Serializer) do
        attribute(:label) { "#{@prefix}#{object.name}" }

        def initialize(object, **)
          super
          @prefix = "#{context&.prefix}:"
        end
      end
      serializer = Class.new(Barley::Serializer) { many :items, serializer: element_serializer }

      result = serializer.new(holder.new([item.new("a")])).with_context(prefix: "ctx").serializable_hash

      assert_equal [{label: "ctx:a"}], result[:items]
    end

    test "nested inline serializers of two named serializers never share a cache entry" do
      build = lambda do |class_name, &users_block|
        Class.new(Barley::Serializer) do
          define_singleton_method(:name) { class_name }
          many(:groups, cache: true) { many(:users, cache: true, &users_block) }
        end
      end
      private_serializer = build.call("PrivateSerializer") { attributes :id, :email }
      public_serializer = build.call("PublicSerializer") do
        attribute(:id) { object.id }
        attribute(:email) { "hidden" }
      end

      private_serializer.new(@user).serializable_hash
      emails = public_serializer.new(@user).serializable_hash[:groups].flat_map { |g| g[:users].map { |u| u[:email] } }

      assert_not_empty emails
      assert_equal ["hidden"], emails.uniq
    end

    test "many uses the serializer of the associated model when none is given" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id
        many :groups
      end
      expected = {
        id: @user.id,
        groups: @user.groups.map { |g| GroupSerializer.new(g).serializable_hash }
      }
      assert_equal(expected, serializer.new(@user).serializable_hash)
    end

    test "it wraps the hash in a root key named after the model" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id, :email
      end
      assert_equal({user: {id: @user.id, email: @user.email}}, serializer.new(@user, root: true).serializable_hash)
    end

    test "a rooted and a flat result never share a cache entry" do
      serializer = Class.new(Barley::Serializer) do
        attributes :id
      end
      rooted = {user: {id: @user.id}}
      flat = {id: @user.id}

      assert_equal(rooted, serializer.new(@user, cache: true, root: true).serializable_hash)
      assert_equal(flat, serializer.new(@user, cache: true).serializable_hash)

      Barley.config.cache_store.clear

      assert_equal(flat, serializer.new(@user, cache: true).serializable_hash)
      assert_equal(rooted, serializer.new(@user, cache: true, root: true).serializable_hash)
    end

    test "many resolves the default serializer of each element" do
      kennel = Struct.new(:animals).new([Dog.new("Rex"), Cat.new("Kit")])
      serializer = Class.new(Barley::Serializer) do
        many :animals
      end
      assert_equal({animals: [{dog: "Rex"}, {cat: "Kit"}]}, serializer.new(kennel).serializable_hash)
    end

    test "many without a serializer does not run a query to pick the first element" do
      user = User.find(@user.id)
      serializer = Class.new(Barley::Serializer) do
        many :groups
      end
      queries = []
      subscriber = ->(*, payload) { queries << payload[:sql] }
      ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") do
        serializer.new(user).serializable_hash
      end
      assert_empty(queries.grep(/ORDER BY .* LIMIT/))
    end

    test "attribute blocks that take a parameter receive the serializer" do
      serializer = Class.new(Barley::Serializer) do
        attribute(:a) { |serializer| serializer.object.id }
        attribute(:b, &proc { |serializer = nil| serializer.object.id })
        attribute(:c) { nil }
      end

      assert_equal({a: @user.id, b: @user.id}, serializer.new(@user).serializable_hash)
    end

    test "keys that are not plain method names are serialized" do
      serializer = Class.new(Barley::Serializer) do
        attribute(:id, key_name: :"foo-bar")
        attribute(:id, key_name: :Foo)
      end

      assert_equal({"foo-bar": @user.id, Foo: @user.id}, serializer.new(@user).serializable_hash)
    end
  end

  class DogSerializer < Barley::Serializer
    attribute :name, key_name: :dog
  end

  class CatSerializer < Barley::Serializer
    attribute :name, key_name: :cat
  end

  Dog = Struct.new(:name)
  Dog.include(Barley::Serializable)
  Cat = Struct.new(:name)
  Cat.include(Barley::Serializable)
end
