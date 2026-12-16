# frozen_string_literal: true

require "generators/barley/serializer/serializer_generator"

module Barley
  class SerializableGenerator < SerializerGenerator
    # The templates are shared with SerializerGenerator, but the USAGE is not
    source_root File.expand_path("../serializer/templates", __dir__)

    # A custom serializer name would not be found by `include Barley::Serializable`, which looks for "#{Model}Serializer"
    remove_class_option :name

    def self.usage_path
      File.expand_path("USAGE", __dir__)
    end

    # The model is updated first, so a missing model fails before any file is generated
    def create_serializer_file
      modify_model_file
      super
    end

    private

    def modify_model_file
      inject_into_class File.join("app/models", class_path, "#{class_name.underscore}.rb"), class_name do
        "  include Barley::Serializable\n"
      end
    end
  end
end
