FactoryBot.define do
  factory :trip_recipient do
    association :trip
    association :recipient
  end
end
