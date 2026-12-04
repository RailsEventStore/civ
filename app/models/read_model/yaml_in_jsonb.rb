module ReadModel
  # Reads and writes YAML documents kept as JSON strings in jsonb columns.
  # Values that are not YAML, like the column defaults, pass through as Rails 7.0 did.
  module YamlInJsonb
    def self.dump(object)
      YAML.dump(object)
    end

    def self.load(payload)
      return payload unless payload.is_a?(String) && payload.start_with?("---")

      YAML.safe_load(payload, permitted_classes: ActiveRecord.yaml_column_permitted_classes, aliases: true)
    end
  end
end
