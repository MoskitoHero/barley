# frozen_string_literal: true

require "test_helper"
require "minitest/mock"

class DummyModelSerializer < Barley::Serializer
end

class OtherDummyModelSerializer < Barley::Serializer
end

module Barley
  class SerializableTest < ActiveSupport::TestCase
    def setup
      @model = DummyModel
    end

    test "it provides a default serializer named after the model name" do
      assert_instance_of(DummyModelSerializer, @model.new.serializer)
    end

    test "it uses the serializer defined in the model" do
      model = OtherDummyModel.new
      assert_instance_of(CustomOtherDummyModelSerializer, model.serializer)
    end

    test "as_json calls the serializer" do
      model = @model.new
      mock = Minitest::Mock.new
      serializer_mock = Minitest::Mock.new
      mock.expect(:class, mock)
      mock.expect(:new, serializer_mock, [model], cache: false, root: false)
      serializer_mock.expect(:serializable_hash, {}, [])

      model.stub(:serializer, mock) do
        model.as_json
      end

      assert_mock mock
      assert_mock serializer_mock
    end

    test "as_json with a custom serializer calls the serializer" do
      model = @model.new
      mock = Minitest::Mock.new
      mock.expect(:serializable_hash, {}, [])
      OtherDummyModelSerializer.stub(:new, mock) do
        model.as_json(serializer: OtherDummyModelSerializer)
      end
      assert_mock mock
    end

    test "as_json with cache calls the serializer with cache" do
      model = @model.new
      mock = Minitest::Mock.new
      serializer_mock = Minitest::Mock.new
      mock.expect(:class, mock)
      mock.expect(:new, serializer_mock, [model], cache: true, root: false)
      serializer_mock.expect(:serializable_hash, {}, [])

      model.stub(:serializer, mock) do
        model.as_json(cache: true)
      end

      assert_mock mock
      assert_mock serializer_mock
    end

    test "as_json with cache and expires_in calls the serializer with cache and expires_in" do
      model = @model.new
      mock = Minitest::Mock.new
      serializer_mock = Minitest::Mock.new
      mock.expect(:class, mock)
      mock.expect(:new, serializer_mock, [model], cache: {expires_in: 1.hour}, root: false)
      serializer_mock.expect(:serializable_hash, {}, [])

      model.stub(:serializer, mock) do
        model.as_json(cache: {expires_in: 1.hour})
      end

      assert_mock mock
      assert_mock serializer_mock
    end

    test "as_json with root calls the serializer with root" do
      model = @model.new
      mock = Minitest::Mock.new
      serializer_mock = Minitest::Mock.new
      mock.expect(:class, mock)
      mock.expect(:new, serializer_mock, [model], cache: false, root: true)
      serializer_mock.expect(:serializable_hash, {}, [])

      model.stub(:serializer, mock) do
        model.as_json(root: true)
      end

      assert_mock mock
      assert_mock serializer_mock
    end

    test "as_json applies only inside the root key" do
      user = users(:one)
      assert_equal({"user" => {"email" => user.email}}, user.as_json(root: true, only: [:email]))
    end

    test "as_json applies except inside the root key" do
      user = users(:one)
      json = user.as_json(root: true, except: [:email])
      assert_equal(["user"], json.keys)
      assert_not_includes(json["user"].keys, "email")
      assert_includes(json["user"].keys, "id")
    end

    test "as_json with root and cache does not change the plain result" do
      user = users(:one)
      user.as_json(root: true, cache: true)
      assert_includes(user.as_json(cache: true).keys, "email")
    end

    test "serializer raises error if default serializer is not defined" do
      assert_raises(Barley::Error) do
        Class.new do
          include Barley::Serializable
        end.new.serializer
      end
    end

    test "as_json raises error if custom serializer is not defined" do
      model = @model.new
      assert_raises(Barley::Error) do
        model.as_json
      end
    end

    test "as_json with only option calls the serializer with only option" do
      model = @model.new
      mock = Minitest::Mock.new
      serializer_mock = Minitest::Mock.new
      mock.expect(:class, mock)
      mock.expect(:new, serializer_mock, [model], cache: false, root: false)
      serializer_mock.expect(:serializable_hash, {}, [])

      model.stub(:serializer, mock) do
        model.as_json(only: [:name])
      end

      assert_mock mock
      assert_mock serializer_mock
    end

    test "as_json with except option calls the serializer with except option" do
      model = @model.new
      mock = Minitest::Mock.new
      serializer_mock = Minitest::Mock.new
      mock.expect(:class, mock)
      mock.expect(:new, serializer_mock, [model], cache: false, root: false)
      serializer_mock.expect(:serializable_hash, {}, [])

      model.stub(:serializer, mock) do
        model.as_json(except: [:name])
      end

      assert_mock mock
      assert_mock serializer_mock
    end

    test "the cache option of serializer is deprecated" do
      assert_deprecated(/cache option of `serializer`/, Barley.deprecator) do
        @model.serializer(DummyModelSerializer, cache: true)
      end
      assert_not_deprecated(Barley.deprecator) do
        @model.serializer(DummyModelSerializer)
      end
    ensure
      @model.serializer(DummyModelSerializer)
    end

    test "as_json does not hide a NameError raised while serializing" do
      serializer = Class.new(Barley::Serializer) do
        attribute(:name) { undefined_name }
      end

      error = assert_raises(NameError) { DummyModel.new.as_json(serializer: serializer) }
      refute_kind_of Barley::Error, error
    end
  end
end

class CustomOtherDummyModelSerializer < Barley::Serializer
end

class DummyModel
  include Barley::Serializable

  def name = "dummy"
end

class OtherDummyModel
  include Barley::Serializable

  serializer CustomOtherDummyModelSerializer
end
