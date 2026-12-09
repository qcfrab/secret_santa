class WishReservationsController < ApplicationController
  before_action :authenticate_user!

  def create
    wish = Wish.find(params[:wish_id])

    if wish.user_id == current_user.id
      redirect_back fallback_location: root_path, alert: "Нельзя забронировать свой подарок"
      return
    end

    reservation = WishReservation.new(wish: wish, user: current_user)

    if reservation.save
      redirect_back fallback_location: root_path, notice: "Подарок забронирован"
    else
      redirect_back fallback_location: root_path, alert: reservation.errors.full_messages.to_sentence
    end
  rescue ActiveRecord::RecordNotUnique
    redirect_back fallback_location: root_path, alert: "Этот подарок уже забронирован"
  end

  def destroy
    reservation = WishReservation.find(params[:id])

    if reservation.user_id != current_user.id
      redirect_back fallback_location: root_path, alert: "Снять бронь может только забронировавший Санта"
      return
    end

    reservation.destroy
    redirect_back fallback_location: root_path, notice: "Бронь снята", status: :see_other
  end
end