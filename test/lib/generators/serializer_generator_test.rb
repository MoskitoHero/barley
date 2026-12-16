# frozen_string_literal: true

require "test_helper"
require "generators/barley/serializer/serializer_generator"
require "minitest/mock"

class SerializerGeneratorTest < Rails::Generators::TestCase
  tests Barley::SerializerGenerator
  destination Rails.root.join("tmp/generators")
  setup :prepare_destination

  teardown do
    FileUtils.rm_rf(destination_root)
  end

  test "it is found as barley:serializer" do
    assert $LOAD_PATH.resolve_feature_path("generators/barley/serializer/serializer_generator")
    assert_equal Barley::SerializerGenerator, Rails::Generators.find_by_namespace("barley:serializer")
  end

  test "should add a serializer file" do
    run_generator %w[post]
    assert_file "app/serializers/post_serializer.rb", /class PostSerializer < Barley::Serializer/
  end

  test "should add the serializer and its test for a namespaced model" do
    run_generator %w[admin/post]
    assert_file "app/serializers/admin/post_serializer.rb", /class Admin::PostSerializer < Barley::Serializer/
    assert_file "test/serializers/admin/post_serializer_test.rb", /class Admin::PostSerializerTest < ActiveSupport::TestCase/
    assert_no_file "app/serializers/admin/admin/post_serializer.rb"
  end

  test "should add a serializer file with custom name" do
    run_generator %w[post --name=CustomPostSerializer]
    assert_file "app/serializers/custom_post_serializer.rb", /class CustomPostSerializer < Barley::Serializer/
  end

  test "should add a serializer test file" do
    run_generator %w[post]
    assert_file "test/serializers/post_serializer_test.rb", /class PostSerializerTest < ActiveSupport::TestCase/
  end

  test "the generated serializer test file is valid Ruby and uses the test helper" do
    run_generator %w[post]
    assert_file "test/serializers/post_serializer_test.rb" do |content|
      assert_includes content, 'require "test_helper"'
      RubyVM::InstructionSequence.compile(content)
    end
  end

  test "should add a serializer test file with custom name" do
    run_generator %w[post --name=CustomPostSerializer]
    assert_file "test/serializers/custom_post_serializer_test.rb", /class CustomPostSerializerTest < ActiveSupport::TestCase/
  end

  test "should add a serializer spec file" do
    mock = Minitest::Mock.new
    def mock.load
      self
    end

    def mock.specs
      [Struct.new(:name).new("rspec-rails")]
    end

    Bundler.stub :load, mock do
      run_generator %w[post]
      assert_file "spec/serializers/post_serializer_spec.rb", /RSpec.describe PostSerializer do/
    end
  end

  test "should add a serializer spec file with custom name" do
    mock = Minitest::Mock.new
    def mock.load
      self
    end

    def mock.specs
      [Struct.new(:name).new("rspec-rails")]
    end

    Bundler.stub :load, mock do
      run_generator %w[post --name=CustomPostSerializer]
      assert_file "spec/serializers/custom_post_serializer_spec.rb", /RSpec.describe CustomPostSerializer do/
    end
  end
end
