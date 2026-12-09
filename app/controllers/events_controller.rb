class EventsController < ApplicationController
  before_action :authenticate_user!

  def index
    @events = current_user.events
  end

  def show
    @event = current_user.events.find(params[:id])
    @participations = @event.participations.includes(:user).order(:created_at, :id)
    @participation = @participations.find { |p| p.user_id == current_user.id }
    @santa_assignment = @participation&.assignment_as_santa
    @giftee_assignment = @participation&.assignment_as_giftee
    @santa_participation = @santa_assignment
    @giftee_participation = @giftee_assignment

    if @santa_assignment.present?
      wish_ids = @santa_assignment.giftee_wishes.pluck(:id)
      @reservations_by_wish_id = WishReservation.where(wish_id: wish_ids).index_by(&:wish_id)
    else
      @reservations_by_wish_id = {}
    end
  end

  def new
    @event = Event.new
  end

  def create
    @event = current_user.organized_events.build(event_params)
    if @event.save
      redirect_to @event, notice: "Игра создана"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def draw
    @event = current_user.organized_events.find(params[:id])
    @event.draw!
    redirect_to @event, notice: "Жеребьёвка проведена"
  rescue Event::DrawError => e
    redirect_to @event, alert: e.message
  end

  def leave
    @event = current_user.events.find(params[:id])
    @event.leave!(current_user)

    respond_to do |format|
      format.html { redirect_to events_path, notice: "Вы покинули игру «#{@event.name}»", status: :see_other }
      format.turbo_stream { redirect_to events_path, notice: "Вы покинули игру «#{@event.name}»", status: :see_other }
    end
  rescue Event::RemoveParticipantError => e
    respond_to do |format|
      format.html { redirect_to @event, alert: e.message, status: :see_other }
      format.turbo_stream { redirect_to @event, alert: e.message, status: :see_other }
    end
  end

  def destroy
    @event = current_user.organized_events.find(params[:id])
    @event.destroy

    respond_to do |format|
      format.html { redirect_to events_path, notice: "Игра удалена", status: :see_other }
      format.turbo_stream { redirect_to events_path, notice: "Игра удалена", status: :see_other }
    end
  end

  private

  def event_params
    params.require(:event).permit(:name, :description, :budget, :exchange_date)
  end
end
