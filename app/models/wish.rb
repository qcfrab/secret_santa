class Wish < ApplicationRecord
  belongs_to :user
  has_one_attached :image
  has_many :wish_reservations, dependent: :destroy
  validates :title, presence: true
end