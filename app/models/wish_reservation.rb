class WishReservation < ApplicationRecord
  belongs_to :wish
  belongs_to :user

  validates :wish_id, uniqueness: true
  validate :user_must_be_secret_santa_for_wish_owner

  private

  def user_must_be_secret_santa_for_wish_owner
    return if wish.blank? || user.blank?

    if wish.user_id == user_id
      errors.add(:base, "Нельзя забронировать собственный подарок")
      return
    end

    santa_participation_ids = Participation.where(user_id: user_id).select(:id)
    giftee_participation_ids = Participation.where(user_id: wish.user_id).select(:id)

    is_santa = Assignment.exists?(
      santa_participation_id: santa_participation_ids,
      giftee_participation_id: giftee_participation_ids
    )

    errors.add(:base, "Вы не являетесь Тайным Сантой для владельца этого вишлиста") unless is_santa
  end
end