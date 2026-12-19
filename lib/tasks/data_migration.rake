namespace :data_migration do
  desc "既存のお土産データをsouvenirsテーブルに移行する"
  task migrate_souvenirs: :environment do
    created_count = 0

    ActiveRecord::Base.transaction do
      TripRecipient.find_each do |trip_recipient|
        souvenirs = trip_recipient.souvenirs.to_a

        if souvenirs.empty?
          trip_recipient.souvenirs.create!(
            name: trip_recipient.souvenir_name,
            purchased: trip_recipient.purchased
          )
          created_count += 1
        elsif souvenirs.size == 1 &&
              souvenirs.first.name == trip_recipient.souvenir_name &&
              souvenirs.first.purchased == trip_recipient.purchased
          next
        else
          raise "移行先のデータが想定と異なります: trip_recipient_id=#{trip_recipient.id}"
        end
      end
    end

    puts "データ移行完了: #{created_count}件作成"
  end
end
