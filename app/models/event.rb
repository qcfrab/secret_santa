class Event < ApplicationRecord
  class DrawError < StandardError; end
  class RemoveParticipantError < StandardError; end
  MIN_PARTICIPANTS = 3

  belongs_to :organizer, class_name: "User"
  has_many :participations, dependent: :destroy
  has_many :users, through: :participations
  has_many :assignments, through: :participations, source: :assignment_as_santa
  has_many :messages, through: :assignments

  enum :status, { waiting: 0, drawn: 1 }

  validates :name, presence: true, length: { maximum: 100 }
  validates :budget, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :invite_code, uniqueness: true

  before_validation :generate_invite_code, on: :create
  after_create :add_organizer_as_participant

  def before_draw?
    return false unless waiting?
    return true if new_record?

    !has_assignments?
  end

  def can_draw?
    before_draw? && participations.count >= MIN_PARTICIPANTS
  end

  def join(user)
    return false if drawn?
    participations.find_or_create_by(user: user).persisted?
  end

  def remove_participant!(participation)
    destroy_participation!(
      participation,
      drawn_message: "Нельзя удалить участника после проведения жеребьёвки",
      organizer_message: "Нельзя удалить организатора игры"
    )
  end

  def leave!(user)
    participation = participations.find_by(user: user)
    destroy_participation!(
      participation,
      drawn_message: "Нельзя покинуть игру после проведения жеребьёвки",
      organizer_message: "Организатор не может покинуть игру"
    )
  end

  def draw!
    raise DrawError, "Нужно минимум #{MIN_PARTICIPANTS} участника" unless can_draw?

    transaction do
      event_participations = participations.to_a.shuffle
      event_participations.each_with_index do |participation, i|
        giftee_participation = event_participations[(i + 1) % event_participations.size]
        Assignment.create!(
          santa_participation: participation,
          giftee_participation: giftee_participation
        )
      end
      drawn!
    end
  end

  private

  def destroy_participation!(participation, drawn_message:, organizer_message:)
    transaction do
      lock!
      raise RemoveParticipantError, drawn_message unless before_draw?
      raise RemoveParticipantError, "Участник не найден в этой игре" unless participation&.event_id == id
      raise RemoveParticipantError, organizer_message if participation.user_id == organizer_id

      participation.destroy!
    end
  end

  def has_assignments?
    participation_ids_scope = participations.select(:id)
    Assignment.where(santa_participation_id: participation_ids_scope)
              .or(Assignment.where(giftee_participation_id: participation_ids_scope))
              .exists?
  end

  def generate_invite_code
    self.invite_code ||= SecureRandom.alphanumeric(8).downcase
  end

  def add_organizer_as_participant
    participations.create!(user: organizer)
  end
end
