class TripRecipient < ApplicationRecord
  belongs_to :trip
  belongs_to :recipient

  has_many :souvenirs, dependent: :destroy

  validates :recipient_id, uniqueness: { scope: :trip_id }
end
