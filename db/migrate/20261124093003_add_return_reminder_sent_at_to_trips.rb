class AddReturnReminderSentAtToTrips < ActiveRecord::Migration[8.1]
  def change
    add_column :trips, :return_reminder_sent_at, :datetime
  end
end
