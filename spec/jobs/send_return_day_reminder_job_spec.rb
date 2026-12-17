require "rails_helper"

RSpec.describe SendReturnDayReminderJob, type: :job do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }

  let!(:trip) do
    create(
      :trip,
      user: user,
      name: "大阪旅行",
      departure_date: Date.current - 2.days,
      return_date: Date.current
    )
  end

  let!(:subscription) do
    create(:push_subscription, user: user)
  end

  let!(:trip_recipient) do
    create(
      :trip_recipient,
      trip: trip,
      recipient: create(:recipient, user: user),
      purchased: false
    )
  end

  around do |example|
    travel_to(Time.zone.local(2026, 11, 24, 7, 0)) do
      example.run
    end
  end

  before do
    allow(WebPushSender).to receive(:call).and_return(true)
  end

  describe "#perform" do
    context "通知対象の旅行の場合" do
      it "正しい内容で通知を送信し、通知済み日時を更新する" do
        # 購入済みのお土産
        create(
          :trip_recipient,
          trip: trip,
          recipient: create(:recipient, user: user),
          purchased: true
        )

        # 別のユーザーのSubscription
        create(:push_subscription, user: create(:user))

        described_class.perform_now

        expect(WebPushSender).to have_received(:call).with(
          subscription: subscription,
          title: "お土産の買い忘れはありませんか？",
          body: "大阪旅行で未購入のお土産が1件あります。"
        ).once

        expect(WebPushSender).to have_received(:call).once
        expect(trip.reload.return_reminder_sent_at).to eq(Time.current)
      end
    end

    context "帰宅日が今日ではない場合" do
      before do
        trip.update!(return_date: Date.current + 1.day)
      end

      it "通知を送信しない" do
        described_class.perform_now

        expect(WebPushSender).not_to have_received(:call)
      end
    end

    context "すべてのお土産が購入済みの場合" do
      before do
        trip_recipient.update!(purchased: true)
      end

      it "通知を送信しない" do
        described_class.perform_now

        expect(WebPushSender).not_to have_received(:call)
      end
    end

    context "既に通知済みの場合" do
      before do
        trip.update!(return_reminder_sent_at: Time.current)
      end

      it "通知を送信しない" do
        described_class.perform_now

        expect(WebPushSender).not_to have_received(:call)
      end
    end

    context "Push送信に失敗した場合" do
      before do
        allow(WebPushSender).to receive(:call).and_return(false)
      end

      it "通知済み日時を更新しない" do
        described_class.perform_now

        expect(WebPushSender).to have_received(:call).once
        expect(trip.reload.return_reminder_sent_at).to be_nil
      end
    end

    context "複数のSubscriptionがあり、一部の送信に成功した場合" do
      let!(:another_subscription) do
        create(:push_subscription, user: user)
      end

      before do
        allow(WebPushSender).to receive(:call)
          .and_return(true, false)
      end

      it "すべてのSubscriptionに送信を試み、通知済み日時を更新する" do
        described_class.perform_now

        expect(WebPushSender).to have_received(:call).with(
          subscription: subscription,
          title: anything,
          body: anything
        ).once

        expect(WebPushSender).to have_received(:call).with(
          subscription: another_subscription,
          title: anything,
          body: anything
        ).once

        expect(trip.reload.return_reminder_sent_at).to eq(Time.current)
      end
    end

    context "通知対象の旅行が複数存在する場合" do
      let!(:another_trip) do
        create(
          :trip,
          user: user,
          name: "京都旅行",
          departure_date: Date.current - 1.day,
          return_date: Date.current
        )
      end

      before do
        create(
          :trip_recipient,
          trip: another_trip,
          recipient: create(:recipient, user: user),
          purchased: false
        )
      end

      it "旅行ごとに通知を送信し、通知済み日時を更新する" do
        described_class.perform_now

        expect(WebPushSender).to have_received(:call).with(
          subscription: subscription,
          title: anything,
          body: "大阪旅行で未購入のお土産が1件あります。"
        ).once

        expect(WebPushSender).to have_received(:call).with(
          subscription: subscription,
          title: anything,
          body: "京都旅行で未購入のお土産が1件あります。"
        ).once

        expect(trip.reload.return_reminder_sent_at).to eq(Time.current)
        expect(another_trip.reload.return_reminder_sent_at).to eq(Time.current)
      end
    end
  end
end
