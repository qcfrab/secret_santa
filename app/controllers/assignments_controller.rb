class AssignmentsController < ApplicationController
  before_action :authenticate_user!

  def show
    @assignment = Assignment.find(params[:id])
    raise ActiveRecord::RecordNotFound unless @assignment.participant?(current_user)

    @messages = @assignment.messages.order(:created_at)
    @message = Message.new

    @is_santa = (current_user.id == @assignment.santa.id)

    if @is_santa
      wish_ids = @assignment.giftee.wishes.pluck(:id)
      @reservations_by_wish_id = WishReservation.where(wish_id: wish_ids).index_by(&:wish_id)
    else
      @reservations_by_wish_id = {}
    end
  end
end