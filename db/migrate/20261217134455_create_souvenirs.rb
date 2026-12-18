class CreateSouvenirs < ActiveRecord::Migration[8.1]
  def change
    create_table :souvenirs do |t|
      t.string :name
      t.boolean :purchased, null: false, default: false
      t.references :trip_recipient, null: false, foreign_key: true

      t.timestamps
    end
  end
end
