class RemoveColumnsFromTripRecipients < ActiveRecord::Migration[8.1]
  def up
    remove_column :trip_recipients, :souvenir_name
    remove_column :trip_recipients, :purchased
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
