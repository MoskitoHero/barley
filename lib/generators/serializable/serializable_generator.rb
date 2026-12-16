# frozen_string_literal: true

require "generators/serializer/serializer_generator"

class SerializableGenerator < SerializerGenerator
  # The templates are shared with SerializerGenerator, but the USAGE is not
  source_root File.expand_path("../serializer/templates", __dir__)

  def self.usage_path
    File.expand_path("USAGE", __dir__)
  end

  def modify_model_file
    inject_into_class File.join("app/models", class_path, "#{class_name.underscore}.rb"), class_name do
      "  include Barley::Serializable\n"
    end
  end
end
