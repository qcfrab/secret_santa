require "test_helper"

class ParticipationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @organizer = create(:user)
    @alice = create(:user)
    @bob = create(:user)
    @event = create(:event, organizer: @organizer)
    @event.join(@alice)
    @event.join(@bob)
    @organizer_participation = @event.participations.find_by!(user: @organizer)
    @alice_participation = @event.participations.find_by!(user: @alice)
    @bob_participation = @event.participations.find_by!(user: @bob)
  end

  test "organizer can remove a participant before the draw without affecting user wishes or other events" do
    alice_wish = create(:wish, user: @alice, title: "Теплый плед")
    other_event = create(:event, organizer: create(:user))
    other_event.join(@alice)
    other_event.join(create(:user))
    other_event.draw!

    sign_in @organizer

    assert_difference("@event.participations.count", -1) do
      assert_no_difference("User.count") do
        assert_no_difference("Wish.count") do
          delete event_participation_path(@event, @alice_participation)
        end
      end
    end

    assert_redirected_to event_path(@event)
    assert_response :see_other
    assert_equal "Участник #{@alice.display_name} удалён из игры", flash[:notice]

    assert_not Participation.exists?(@alice_participation.id)
    assert_not_includes @event.reload.users, @alice
    assert @alice.reload.persisted?
    assert alice_wish.reload.persisted?
    assert_includes other_event.reload.users, @alice
    assert other_event.drawn?
  end

  test "organizer removal supports turbo_stream format" do
    sign_in @organizer

    assert_difference("Participation.count", -1) do
      delete event_participation_path(@event, @alice_participation), as: :turbo_stream
    end

    assert_redirected_to event_path(@event)
    assert_response :see_other
    assert_equal "Участник #{@alice.display_name} удалён из игры", flash[:notice]
  end

  test "removed participant can no longer access the event and draw requires 3 participants again" do
    sign_in @organizer
    delete event_participation_path(@event, @bob_participation)
    assert_redirected_to event_path(@event)

    assert_equal 2, @event.reload.participations.count
    assert_not @event.can_draw?

    sign_in @bob
    get event_path(@event)
    assert_response :not_found
  end

  test "organizer cannot remove themselves from the event" do
    sign_in @organizer

    assert_no_difference("Participation.count") do
      delete event_participation_path(@event, @organizer_participation)
    end

    assert_redirected_to event_path(@event)
    assert_response :see_other
    assert_equal "Нельзя удалить организатора игры", flash[:alert]
    assert @organizer_participation.reload.persisted?
  end

  test "organizer cannot remove any participant after the draw has happened" do
    @event.draw!
    sign_in @organizer

    assert_no_difference("Participation.count") do
      assert_no_difference("Assignment.count") do
        delete event_participation_path(@event, @alice_participation)
      end
    end

    assert_redirected_to event_path(@event)
    assert_response :see_other
    assert_equal "Нельзя удалить участника после проведения жеребьёвки", flash[:alert]
    assert @alice_participation.reload.persisted?
  end

  test "organizer cannot remove a participant if assignments already exist even when status is waiting" do
    Assignment.create!(santa_participation: @alice_participation, giftee_participation: @bob_participation)
    sign_in @organizer

    assert_no_difference("Participation.count") do
      delete event_participation_path(@event, @alice_participation)
    end

    assert_redirected_to event_path(@event)
    assert_equal "Нельзя удалить участника после проведения жеребьёвки", flash[:alert]
    assert @alice_participation.reload.persisted?
  end

  test "non-organizer participant cannot remove another participant" do
    sign_in @alice

    assert_no_difference("Participation.count") do
      delete event_participation_path(@event, @bob_participation)
    end

    assert_response :not_found
    assert @bob_participation.reload.persisted?
  end

  test "non-organizer participant cannot remove themselves via admin endpoint" do
    sign_in @alice

    assert_no_difference("Participation.count") do
      delete event_participation_path(@event, @alice_participation)
    end

    assert_response :not_found
    assert @alice_participation.reload.persisted?
  end

  test "unrelated user cannot remove a participant" do
    sign_in create(:user)

    assert_no_difference("Participation.count") do
      delete event_participation_path(@event, @alice_participation)
    end

    assert_response :not_found
    assert @alice_participation.reload.persisted?
  end

  test "unauthenticated user cannot remove a participant" do
    assert_no_difference("Participation.count") do
      delete event_participation_path(@event, @alice_participation)
    end

    assert_redirected_to new_user_session_path
    assert @alice_participation.reload.persisted?
  end

  test "organizer cannot remove a participation from another event" do
    other_event = create(:event, organizer: create(:user))
    stranger = create(:user)
    other_event.join(stranger)
    stranger_participation = other_event.participations.find_by!(user: stranger)

    sign_in @organizer

    assert_no_difference("Participation.count") do
      delete event_participation_path(@event, stranger_participation)
    end

    assert_response :not_found
    assert stranger_participation.reload.persisted?
  end

  test "show view renders participant remove buttons and confirmation modals only for organizer before draw" do
    sign_in @organizer
    get event_path(@event)
    assert_response :success

    assert_select "##{dom_id(@organizer_participation)} .participant-remove-btn", count: 0
    assert_select "##{dom_id(@organizer_participation, :remove_modal)}", count: 0

    [ @alice_participation, @bob_participation ].each do |participation|
      assert_select "##{dom_id(participation)} button.participant-remove-btn"
      assert_select "dialog##{dom_id(participation, :remove_modal)}.modal-dialog" do
        assert_select "button", text: "Отмена"
        assert_select "form.button_to[action=?]", event_participation_path(@event, participation) do
          assert_select "button.btn.btn-danger.btn-sm", text: "Удалить"
        end
      end
    end
    assert_select "[data-turbo-confirm]", count: 0
  end

  test "show view hides participant remove buttons for non-organizer participants" do
    sign_in @alice
    get event_path(@event)
    assert_response :success

    assert_select ".participant-remove-btn", count: 0
    assert_select "form.button_to[action=?]", event_participation_path(@event, @bob_participation), count: 0
  end

  test "show view hides participant remove buttons after the draw" do
    @event.draw!
    sign_in @organizer
    get event_path(@event)
    assert_response :success

    assert_select ".participant-remove-btn", count: 0
    assert_select "form.button_to[action=?]", event_participation_path(@event, @alice_participation), count: 0
  end
end
