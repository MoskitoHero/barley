# Changelog

## Unreleased

### 🧹 Refactoring

- `with_context` builds the `Struct` class of the context once per list of keys instead of on every call, which is about 6 times faster and allocates 5 objects instead of 24. Values are never shared between calls.

## 0.10.0 (2026-12-17)

### 💥 BREAKING CHANGES

- The generators are now namespaced as documented in the README. The `serializer` and `serializable` commands no longer exist.

  ```sh
  rails generate barley:serializer User
  rails generate barley:serializable User
  ```

- Removed the `--name` option from `rails generate barley:serializable`. The model failed to load with a custom serializer name, because `include Barley::Serializable` looks for `<Model>Serializer`. The `barley:serializer` generator keeps its `--name` option.

### ⚠️ Deprecations

- The `cache:` option of `serializer` in a model is deprecated and will be removed in 1.0. It only ever applied to the model's `serializer` method, never to `as_json` or to associations. Pass `cache:` to `as_json`, or to the serializer, instead:

  ```ruby
  user.as_json(cache: true)
  UserSerializer.new(user, cache: true).serializable_hash
  ```

### 🐛 Bug fixes

#### Serialization

- Fixed `many` raising a `NameError` when no serializer is given. It now uses the default serializer of each element, like `one` does, and no longer runs an extra query to find the first element

  ```ruby
  class UserSerializer < Barley::Serializer
      attributes :id, :name
      many :posts # uses PostSerializer
  end
  ```

- Fixed a serializer with no attributes of its own raising instead of inheriting its parent's
- `many` builds a serializer for each element, so memoizing in an instance variable no longer leaks one record's value into the next

  ```ruby
  attribute :shout do
    @shout ||= object.title.upcase # used to return the first post's title for every post
  end
  ```

#### `root`, `only` and `except`

- Fixed the `root: true` option raising a `NameError`, and `as_json` turning any `NameError` raised while serializing into a misleading "Could not find serializer" `Barley::Error`
- Fixed `only` / `except` being applied to the root key instead of the attributes when `root: true`

  ```ruby
  user.as_json(root: true, only: [:id])
  # => { user: { id: 1 } }
  ```

#### Caching

- Fixed cache entries being shared between two serializers of the same record, and between rooted and flat results. Cache entries from earlier versions are not reused
- `many` now really caches its elements when you pass `cache:`, instead of silently ignoring it. Entries only expire with `expires_in` or when a record's `updated_at` changes (one second precision), so anything nested in a cached record stays stale until then

  ```ruby
  many :posts, cache: {expires_in: 1.hour}
  ```

- Nothing is cached anymore when a `context` is set, or for a record without an `id`. Unsaved records used to share a single entry
- `cache: true` no longer overrides the default expiry of your cache store

#### Generators

- Fixed the generators repeating the namespace of the model in the paths. A custom `--name` of `barley:serializer` is now relative to `app/serializers`, so give it with its namespace

  ```sh
  rails generate barley:serializer Admin::Post
  # app/serializers/admin/post_serializer.rb (was app/serializers/admin/admin/post_serializer.rb)
  rails generate barley:serializer Admin::Post --name=Admin::CustomPostSerializer
  ```

- Fixed the Minitest file created by the generators, which was not valid Ruby and required `rails_helper` instead of `test_helper`

### 🧹 Refactoring

- Serializers now generate their hash code once, when they are defined. Collections are about 40% faster (939 to 1331 i/s) and single resources about 9% (Ruby 3.4, YJIT), at the cost of about 20% more memory on collections, since `many` builds a serializer per element
- Simplified the configuration code and the serializer DSL internals, and deduplicated the inline serializer definition in `one` and `many` and the generators' code and templates. Removed the `Barley::Cache` wrapper (the configured cache store is used directly)

### 🛠️ Chores

#### CI and dependencies

- Updated the gem publishing workflow to Ruby 3.2, the minimum supported version
- Added Ruby 4.0 to the CI test matrix
- Added Rails 7.1, 7.2, 8.0 and 8.1 to the CI test matrix. Use `RAILS_VERSION=7.2 bundle install` to test against a given Rails version locally
- Added the `minitest-mock` development dependency, as Minitest 6 no longer ships `minitest/mock`
- Removed an empty Rake task stub

#### Benchmarks

- Added `benchmarks/regression.rb`, which compares the speed and allocations of Barley with a git revision and needs no extra gem
- Replaced the unmaintained JSerializer, SimpleAMS and FastSerializer with Grape::Entity and Oj::Serializer, and removed the unused `pg` and Primalize gems
- Upgraded the benchmarks to Rails 8 and refreshed their results with the latest version of every gem (the results of the non-default YJIT and OJ configurations are removed from their README)
- Fixed the Representable benchmark of a single resource, which output its comments as `#<Comment:0x...>` instead of hashes

## 0.9.0 (2025-04-29)

### 💥 BREAKING CHANGES

- `except` and `only` keywords introduced in 0.7.0 are now removed from `Serializer.new` arguments. They are still available on the `Model.as_json` method.

### 🧹 Refactoring

- Major performance improvements, both with and without YJIT enabled. This represents an average 60% speed increase and 3 times smaller memory footprint.

### 🛠️ Chores

- Updated the link to benchmarks

## 0.8.0 (2025-04-25)

### 🛠 Chores

- Drop support for EOL Ruby versions < 3.2
- Drop support for EOL Rails versions < 7.1
- Update dependencies and github actions accordingly

## v0.7.0 (2024-09-25)

### ✨New features

- Added the `only` and `except` options to the `attributes` method. This allows you to specify which attributes to include or exclude from the serialization. Will also work with nested associations.

  ```ruby
  class UserSerializer < Barley::Serializer
      attributes :id, :name, :email
  end

  Serializer.new(User.last, only: [:id, :name]).serializable_hash
  # => { id: 1, name: "John Doe" }
  User.last.as_json(only: [:id, :name])
  # => { id: 1, name: "John Doe" }
  ```

  ```ruby
  class UserSerializer < Barley::Serializer
      attributes :id, :name, :email
  end

  Serializer.new(User.last, except: [:email]).serializable_hash
  # => { id: 1, name: "John Doe" }
  ```

  See the README for more details.
- Added the possibility to pass the context to a `scope` proc / lambda in a `many` association.

  ```ruby
  class UserSerializer < Barley::Serializer
      attributes :id, :name
      many :posts, scope: ->(context) { where("language > ?", context[:language]) } do
          attributes :id, :title
      end
  end

  Serializer.new(User.last, context: {language: "en_US"}).serializable_hash
  # => { id: 1, name: "John Doe", posts: [{ id: 1, title: "My first post" }] }
  ```

  See the README for more details.

## v0.6.2 (2024-06-17)

### ✨New features

- Improved error handling of type inconsistencies: now the serializer will raise a `Barley::InvalidAttributeError` if the object's attribute is not of the specified type. This error will include the attribute name, the expected type, and the actual type of the attribute.

  ```ruby
  class UserSerializer < Barley::Serializer
      attributes name: Types::Strict::Integer
  end

  Serializer.new(User.last).serializable_hash
  # => Barley::InvalidAttributeError: Invalid value type found for attribute name::Integer: Bob::String"
  ```

## v0.6.1 (2024-06-14)

`v0.6.1` is a patch release that fixes a bug in the `scope` argument of the `many` method.

## v0.6.0 (2024-06-14)

### ✨New features

- Added the `context` argument to the serializer's `initialize` method. This allows you to pass a context hash to the serializer, which can be used to pass arguments to the serializer, that can be used with a `context` object within the serializer definition.

  ```ruby
  class UserSerializer < Barley::Serializer
      attributes :id, :name

      def name
      if context[:upcase]
          object.name.upcase
      else
          object.name
      end
      end
  end

  Serializer.new(User.last, context: {upcase: true}).serializable_hash
  # => { id: 1, name: "JOHN DOE" }
  ```

  As a side effect, the context is now available in nested associations as well.
- Added the `scope` argument to the `many` method. This scope can either be a keyword referring to a named scope available on the object, or a lambda that will be called with the object as an argument. This allows you to filter the associated objects.

  ```ruby
  class UserSerializer < Barley::Serializer
      attributes :id, :name
      many :posts, scope: :published do
          attributes :id, :title
      end

      many :posts, key: :popular, scope: -> { where("views > 10_000").order(views: :desc).limit(5) } do
          attributes :id, :title
      end
  end
  ```

  See the README for more details.

### 📝 Documentation

- Updated the README to include the new `context` and `scope` arguments.

### 🧪 Tests

- Added tests for the `context` and `scope` arguments

### 🛠️ Chores

- Updated github actions image to v4

## v0.5.0 (2024-04-19)

### ✨New features

- Added the `with_context` method to the serializer. This method allows you to pass a context hash to the serializer, which can be used to pass arguments to the serializer, that can be used with a `context` object within the serializer definition.

  ```ruby
  class UserSerializer < Barley::Serializer
      attributes :id, :name

      def name
      if context[:upcase]
          object.name.upcase
      else
          object.name
      end
      end
  end

  Serializer.new(User.last).with_context(upcase: true).serializable_hash
  # => { id: 1, name: "JOHN DOE" }
  ```

  See the README for more details.

### 📝 Documentation

- Updated the README to include the new `with_context` method.

### 🧪 Tests

- Added tests for the `with_context` method
- Added benchmark tests

## v0.4.1 (2023-10-27)

### 🐛 Bug fixes

- Fixed the `as_json` method to comply with rails standards. It now accepts an `option` hash as an argument, which allows usage on an `Array` - and therefore on `ActiveRecord::Relation` - as well as on a single object. Updated the documentation to reflect this change. This does not break compatibility with previous versions.

## v0.4.0 (2023-10-19)

### ✨New features

- Added type-checking to the `attributes` and `attribute` methods. Now you can do:

  ```ruby
  attributes id: Types::Strict::Integer, name: Types::Strict::String
  attribute :created_at, type: Types::Strict::Time
  ```

  and the serializer will raise an error if the object's attribute is not of the specified type. See the README for more details.

### 📝 Documentation

- Updated the README to include the new type-checking feature.
- Added YARD documentation. API documentation is available [here](https://rubydoc.info/github/MoskitoHero/barley/main)

## v0.3.0 (2023-10-18)

### ✨New features

- Expanded Barley::Serializer and Barley::Serializable to handle optional root serialization.

```ruby
User.last.as_json(root: true)
# => { user: { id: 1, name: "John Doe", email: "john.doe@example" } }
```

### 🐛 Bug fixes

- Fix the cache key when no `updated_at` column is defined

### 🧪 Tests

- Also updated the relevant test cases to verify the new functionality.

### 🧹 Refactoring

- The 'as_json' method was replaced with 'serializable_hash' in the Serializer.

## v0.2.0 (2023-10-11)

### ✨New features

- Added the ability to define associations with blocks. [They can be nested all the way](https://github.com/MoskitoHero/barley#associations-with-blocks), so you can do:

  ```ruby
  one :group do
    attributes :id, :name
  end
  ```

  ```ruby
  many :posts do
    attributes :id, :title, :body

    one :author do
      attributes :name, :email

      one :profile, key_name: :author_profile do
        attributes :id, :bio
      end
    end
  end
  ```

- Added the ability to define a key name on `attribute`, `one` and `many` associations.

  ```ruby
  attribute :created_at, key_name: :post_created_at

  one :author, key_name: :post_author

  many :comments, key_name: :post_comments do
    attributes :id, :body
  end
  ```

### 🐛 Bug fixes

- Changed the cache key to use the object class name.

### 📝 Documentation

- Updated README and CHANGELOG

### 🧪 Tests

- Added tests on serializer.rb

### 🧹 Refactoring

- Reorganized the code in serializer.rb
- Updated RBS method signatures

## v0.1.0 (2023-10-10)

- Initial release
