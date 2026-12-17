class SendReturnDayReminderJob < ApplicationJob
  queue_as :default

  def perform
    Trip.where(
      return_date: Date.current,
      return_reminder_sent_at: nil
    ).find_each do |trip|
      send_reminder(trip)
    end
  end

  private

  def send_reminder(trip)
    unpurchase_count =
      trip.trip_recipients.where(purchased: false).count

    return if unpurchase_count.zero?

    if send_to_subscriptions(trip, unpurchase_count)
      trip.update!(return_reminder_sent_at: Time.current)
    end
  end

  def send_to_subscriptions(trip, unpurchase_count)
    sent = false

    trip.user.push_subscriptions.find_each do |subscription|
      success = WebPushSender.call(
        subscription: subscription,
        title: I18n.t("notifications.return_day_reminder.title"),
        body: I18n.t("notifications.return_day_reminder.body", trip_name: trip.name, count: unpurchase_count)
      )

      sent = true if success
    end

    sent
  end
end
