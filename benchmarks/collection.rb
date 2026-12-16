# Benchmark script to run varieties of JSON serializers
# Fetch Barley from local, otherwise fetch latest from RubyGems

require_relative "prep"

# --- Alba serializers ---

require "alba"

Alba.inflector = :active_support

class AlbaCommentResource
  include ::Alba::Resource

  attributes :id, :body
end

class AlbaPostResource
  include ::Alba::Resource

  attributes :id, :body
  attribute :commenter_names do |post|
    post.commenters.pluck(:name)
  end
  many :comments, resource: AlbaCommentResource
end

class AlbaCommentWithTransformationResource < AlbaCommentResource
  transform_keys :lower_camel
end

class AlbaPostWithTransformationResource < AlbaPostResource
  many :comments, resource: AlbaCommentWithTransformationResource

  transform_keys :lower_camel
end

# --- ActiveModelSerializer serializers ---

require "active_model_serializers"

ActiveModelSerializers.logger = Logger.new(nil)

class AMSCommentSerializer < ActiveModel::Serializer
  attributes :id, :body
end

class AMSPostSerializer < ActiveModel::Serializer
  attributes :id, :body
  attribute :commenter_names
  has_many :comments, serializer: AMSCommentSerializer

  def commenter_names
    object.commenters.pluck(:name)
  end
end

# --- Barley serializers ---

require "barley"

class BarleyCommentSerializer < Barley::Serializer
  attributes :id, :body
end

class BarleyPostSerializer < Barley::Serializer
  attributes :id, :body
  attribute :commenter_names
  many :comments, serializer: BarleyCommentSerializer

  def commenter_names
    object.commenters.pluck(:name)
  end
end

class BarleyCachedCommentsPostSerializer < BarleyPostSerializer
  attributes :id, :body
  attribute :commenter_names
  many :comments, serializer: BarleyCommentSerializer, cache: true
end

# --- Blueprint serializers ---

require "blueprinter"

class CommentBlueprint < Blueprinter::Base
  fields :id, :body
end

class PostBlueprint < Blueprinter::Base
  fields :id, :body, :commenter_names
  association :comments, blueprint: CommentBlueprint

  def commenter_names
    commenters.pluck(:name)
  end
end

# --- Grape::Entity serializers ---

require "grape_entity"

class GrapeCommentEntity < Grape::Entity
  expose :id, :body
end

class GrapePostEntity < Grape::Entity
  expose :id, :body, :commenter_names
  expose :comments, using: GrapeCommentEntity
end

# --- Oj::Serializer serializers ---

require "oj_serializers"

class OjCommentSerializer < Oj::Serializer
  object_as :comment

  attributes :id, :body
end

class OjPostSerializer < Oj::Serializer
  object_as :post

  attributes :id, :body, :commenter_names
  has_many :comments, serializer: OjCommentSerializer
end

# --- Panko serializers ---
#

require "panko_serializer"

class PankoCommentSerializer < Panko::Serializer
  attributes :id, :body
end

class PankoPostSerializer < Panko::Serializer
  attributes :id, :body, :commenter_names

  has_many :comments, serializer: PankoCommentSerializer

  def commenter_names
    object.commenters.pluck(:name)
  end
end

# --- Representable serializers ---

require "representable"

class CommentRepresenter < Representable::Decorator
  include Representable::JSON

  property :id
  property :body
end

class PostsRepresenter < Representable::Decorator
  include Representable::JSON::Collection

  items class: Post do
    property :id
    property :body
    property :commenter_names
    collection :comments, decorator: CommentRepresenter
  end

  def commenter_names
    commenters.pluck(:name)
  end
end

require "turbostreamer"
TurboStreamer.set_default_encoder(:json, :oj)

class TurbostreamerSerializer
  def initialize(posts)
    @posts = posts
  end

  def to_json(*_args)
    TurboStreamer.encode do |json|
      json.array! @posts do |post|
        json.object! do
          json.extract! post, :id, :body, :commenter_names

          json.comments post.comments do |comment|
            json.object! do
              json.extract! comment, :id, :body
            end
          end
        end
      end
    end
  end
end

# --- Test data creation ---

100.times do |i|
  post = Post.create!(body: "post#{i}")
  user1 = User.create!(name: "John#{i}")
  user2 = User.create!(name: "Jane#{i}")
  10.times do |n|
    post.comments.create!(commenter: user1, body: "Comment1_#{i}_#{n}")
    post.comments.create!(commenter: user2, body: "Comment2_#{i}_#{n}")
  end
end

posts = Post.all.includes(:comments, :commenters)

# --- Store the serializers in procs ---

alba = proc { AlbaPostResource.new(posts).serialize }
alba_with_transformation = proc { AlbaPostWithTransformationResource.new(posts).serialize }
alba_inline = proc do
  Alba.serialize(posts) do
    attributes :id, :body
    attribute :commenter_names do |post|
      post.commenters.pluck(:name)
    end
    many :comments do
      attributes :id, :body
    end
  end
end
ams = proc { ActiveModelSerializers::SerializableResource.new(posts, {each_serializer: AMSPostSerializer}).to_json }
barley = proc { posts.map { |post| BarleyPostSerializer.new(post).serializable_hash }.to_json }
barley_cache = proc { posts.map { |post| BarleyPostSerializer.new(post, cache: true).serializable_hash }.to_json }
barley_cache_many = proc { posts.map { |post| BarleyCachedCommentsPostSerializer.new(post).serializable_hash }.to_json }
blueprinter = proc { PostBlueprint.render(posts) }
grape_entity = proc { GrapePostEntity.represent(posts).to_json }
oj_serializers = proc { OjPostSerializer.many(posts).to_json }
panko = proc { Panko::ArraySerializer.new(posts, each_serializer: PankoPostSerializer).to_json }
rails = proc do
  posts.to_json(include: {comments: {only: %i[id body]}}, methods: [:commenter_names])
end
representable = proc { PostsRepresenter.new(posts).to_json }
turbostreamer = proc { TurbostreamerSerializer.new(posts).to_json }

# --- Execute the serializers to check their output ---
puts "Checking outputs..."
correct = alba.call
parsed_correct = JSON.parse(correct)
{
  alba_inline: alba_inline,
  ams: ams,
  barley: barley,
  barley_cache: barley_cache,
  barley_cache_many: barley_cache_many,
  blueprinter: blueprinter,
  grape_entity: grape_entity,
  oj_serializers: oj_serializers,
  panko: panko,
  rails: rails,
  representable: representable,
  turbostreamer: turbostreamer
}.each do |name, serializer|
  result = serializer.call
  parsed_result = JSON.parse(result)
  puts "#{name} yields wrong output: #{parsed_result}" unless parsed_result == parsed_correct
end

# --- Run the benchmarks ---

benchmark_body = lambda do |x|
  x.report(:alba, &alba)
  x.report(:alba_with_transformation, &alba_with_transformation)
  x.report(:alba_inline, &alba_inline)
  x.report(:ams, &ams)
  x.report(:barley, &barley)
  x.report(:barley_cache, &barley_cache)
  x.report(:barley_cache_many, &barley_cache_many)
  x.report(:blueprinter, &blueprinter)
  x.report(:grape_entity, &grape_entity)
  x.report(:oj_serializers, &oj_serializers)
  x.report(:panko, &panko)
  x.report(:rails, &rails)
  x.report(:representable, &representable)
  x.report(:turbostreamer, &turbostreamer)

  x.compare!
end

require "benchmark/ips"
Benchmark.ips(&benchmark_body)

require "benchmark/memory"
Benchmark.memory(&benchmark_body)

# --- Show gem versions ---

puts "Gem versions:"
gems = %w[alba active_model_serializers barley blueprinter grape-entity oj_serializers panko_serializer representable
  turbostreamer]
Bundler.load.specs.each do |spec|
  puts "#{spec.name}: #{spec.version}" if gems.include?(spec.name)
end
