class AddIotFieldsToFincas < ActiveRecord::Migration[8.1]
  def change
    add_column :fincas, :iot_token, :string, default: nil
    add_column :fincas, :iot_enabled, :boolean, default: false, null: false
  end
end
