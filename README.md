![Barley loqo](https://i.imgur.com/cJJRA0i.png)

![Test suite badge](https://github.com/MoskitoHero/barley/actions/workflows/ruby.yml/badge.svg)
[![Gem Version](https://badge.fury.io/rb/barley.svg)](https://badge.fury.io/rb/barley)
![Static Badge](https://img.shields.io/badge/Cereal%20-%20100%25%20-%20darklime)

Barley is a fast and efficient ActiveModel serializer, in pure Ruby.

Cerealize your ActiveModel objects into flat hashes with a clear, yet versatile DSL, and caching and type-checking baked in. Our daily bread is to make your API faster.

## Why Barley?

- **Fast without a C extension.** On a collection, Barley is faster than Alba, Blueprinter, Turbostreamer and AMS, with nothing to compile.
- **Light on memory, and lighter with a cache.** A cached single resource allocates 2.7 kB, about a third of what Panko or oj_serializers allocate, and serializes about 4 times faster.
- **A familiar DSL.** `attributes`, `one`, `many`, scopes, inline blocks and context: if you have used AMS, you already know it.

The figures come from the [benchmarks](https://github.com/MoskitoHero/barley/tree/main/benchmarks#readme), which you can run yourself. Caching pays off when serializing costs more than reading your cache store, so measure it on your own data.

## Installation

```ruby
gem "barley"
```

Barley is tested on Ruby 3.2, 3.3, 3.4 and 4.0, and requires Rails 7.1 or later.

## Quick start

Include `Barley::Serializable` in your model. It looks for a serializer named after it (`UserSerializer` for `User`).

```ruby
# app/models/user.rb
class User < ApplicationRecord
  include Barley::Serializable
end
```

Define the attributes and associations in the serializer.

```ruby
# app/serializers/user_serializer.rb
class UserSerializer < Barley::Serializer
  attributes :id, :name
  attribute :updated_at, key_name: :last_change

  attribute :full_name do
    "#{object.first_name} #{object.last_name}"
  end

  one :group
  many :posts, scope: :published

  one :profile do
    attributes :avatar, :social_url
  end
end
```

Then call `as_json` on your model.

```ruby
User.find(1).as_json
```

An attribute whose value is `nil` is left out of the hash (`false` is kept). A `one` association that is `nil` gives `{}`, and an empty `many` gives `[]`.

The [API documentation](https://rubydoc.info/github/MoskitoHero/barley/main) lists every method and option, with examples.

## Guides

### Associations

`one` and `many` share the options below, shown on `many`. `scope` is for `many` only.

```ruby
many :posts, key_name: :articles                       # key in the output
many :posts, serializer: CustomPostSerializer          # instead of PostSerializer
many :posts, cache: {expires_in: 1.hour}               # see Caching
many :posts, scope: :published                         # a named scope of the associated model
many :posts, scope: -> { where(published: true) }      # or a lambda
many :posts, scope: ->(context) { where(language: context.language) }
```

Give a block instead of a `serializer` to define the nested serializer inline. All the options above still apply.

```ruby
many :posts, key_name: :featured do
  attributes :id, :title

  one :author do
    attributes :name, :email
  end
end
```

### Context

Pass extra data to a serializer with `with_context`. It is available as `context` in blocks and in `scope` lambdas, and in every nested serializer.

```ruby
class PostSerializer < Barley::Serializer
  attribute :is_owner do
    object.user == context.current_user
  end
end

PostSerializer.new(post).with_context(current_user: current_user).serializable_hash
```

`with_context` builds a Struct from the hash. To use your own object, pass it directly: `PostSerializer.new(post, context: my_context)`.

### Caching

Turn caching on for one call, for one serializer, or for one association.

```ruby
user.as_json(cache: true)                                  # or cache: {expires_in: 1.hour}
UserSerializer.new(user, cache: true).serializable_hash
```

The `cache:` option of `serializer UserSerializer, cache: true` in a model is deprecated: it only applies to `user.serializer`, never to `as_json`. Pass `cache:` to `as_json` or to the serializer instead.

The cache key is built from the serializer, the class, the id and `updated_at`. A change of `updated_at` (one second granularity) selects a new key, and the old entry stays in the store until the store evicts it or its `expires_in` passes; with no `expires_in`, the store's own default expiry applies. An association nested in a cached object stays stale until the object's `updated_at` changes or its entry expires. Nothing is cached when a `context` is set, since the key ignores it, nor for an object without an `id` (an unsaved record). The default store is `ActiveSupport::Cache::MemoryStore`. Change it in an initializer:

```ruby
# config/initializers/barley.rb
Barley.configure do |config|
  config.cache_store = ActiveSupport::Cache::RedisCacheStore.new
end
```

### Type checking

Barley checks and coerces attribute values with [dry-types](https://dry-rb.org/gems/dry-types/main/). A value of the wrong type raises an error.

```ruby
module Types
  include Dry.Types()
end

class UserSerializer < Barley::Serializer
  attributes id: Types::Strict::Integer, name: Types::Strict::String

  attribute :role, type: Types::Coercible::String do
    object.role.integer_or_string_coercible_value
  end
end
```

### Generators

```shell
rails generate barley:serializer User       # the serializer and its test or spec
rails generate barley:serializable User     # the same, plus the module in the model
```

Run them with `--help` for the options.

## Design choices

- **`as_json` is overridden.** The serializer is the only place that defines the output, so `include` is not supported. `only` and `except` apply to the top-level keys of the resulting hash (the keys inside the root with `root: true`). Pass `serializer:` or `cache:` to choose a serializer or cache for one call: `user.as_json(serializer: CustomUserSerializer, cache: true)`.
- **No JSON:API.** We prefer to keep it simple and fast.

## Contributing

Bug reports, feature ideas and code are welcome. See the [contributing guidelines](CONTRIBUTING.md), the [code of conduct](CODE_OF_CONDUCT.md) and the [security policy](SECURITY.md).

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

The logo is made from an asset from [onlinewebfonts.com](https://www.onlinewebfonts.com/icon), licensed by CC BY 4.0.
