FactoryBot.define do
  factory :souvenir do
    association :trip_recipient
    name { "東京ばな奈" }
    purchased { false }

    trait :purchased do
      purchased { true }
    end
  end
end
