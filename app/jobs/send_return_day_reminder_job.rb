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
        title: "お土産の買い忘れはありませんか？",
        body: "#{trip.name}で未購入のお土産が#{unpurchase_count}件あります。"
      )

      sent = true if success
    end

    sent
  end
end
