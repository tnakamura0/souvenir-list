class TripRecipient < ApplicationRecord
  self.ignored_columns += %w[souvenir_name purchased]

  belongs_to :trip
  belongs_to :recipient

  has_many :souvenirs, dependent: :destroy

  validates :recipient_id, uniqueness: { scope: :trip_id }
end
