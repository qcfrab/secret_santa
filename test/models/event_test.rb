require "test_helper"

class EventTest < ActiveSupport::TestCase
  setup do
    @organizer = create_user
    @event = Event.create!(name: "Офис 2026", organizer: @organizer)
  end

  test "генерирует invite_code" do
    assert_equal 8, @event.invite_code.length
  end

  test "организатор автоматически становится участником" do
    assert_includes @event.users, @organizer
  end

  test "без названия невалиден" do
    assert_not Event.new(organizer: @organizer).valid?
  end

  # --- контекст: join
  test "join добавляет участника один раз" do
    user = create_user
    2.times { @event.join(user) }
    assert_equal 2, @event.participations.count
  end

  test "join после жеребьёвки возвращает false" do
    2.times { @event.join(create_user) }
    @event.draw!
    assert_not @event.join(create_user)
  end

  test "can_draw? ложно, пока меньше 3 участников" do
    assert_not @event.can_draw?
  end

  test "draw! создаёт назначение на каждого и меняет статус" do
    2.times { @event.join(create_user) }
    @event.draw!
    assert_equal 3, @event.assignments.count
    assert @event.drawn?
  end

  test "draw! никого не назначает самому себе, получатели уникальны" do
    4.times { @event.join(create_user) }
    @event.draw!
    assert @event.assignments.none? { |a| a.santa_participation_id == a.giftee_participation_id }
    assert_equal 5, @event.assignments.map(&:giftee_participation_id).uniq.size
    assert_equal 5, @event.assignments.map(&:santa_participation_id).uniq.size
  end

  test "draw! падает, если участников мало" do
    assert_raises(Event::DrawError) { @event.draw! }
  end

  test "draw! нельзя вызвать дважды" do
    2.times { @event.join(create_user) }
    @event.draw!
    assert_raises(Event::DrawError) { @event.draw! }
  end

  test "destroy каскадно удаляет участников, назначения и их сообщения" do
    2.times { @event.join(create_user) }
    @event.draw!
    assignment = @event.assignments.first
    message = assignment.messages.create!(body: "Тестовое сообщение", from_santa: true)

    assert_difference("Event.count", -1) do
      assert_difference("Participation.count", -3) do
        assert_difference("Assignment.count", -3) do
          assert_difference("Message.count", -1) do
            @event.destroy
          end
        end
      end
    end

    assert_not Assignment.exists?(assignment.id)
    assert_not Message.exists?(message.id)
  end

  test "remove_participant! удаляет участие до жеребьёвки, не затрагивая пользователя, его желания и другие игры" do
    alice = create_user
    wish = alice.wishes.create!(title: "Шарф")
    @event.join(alice)
    alice_participation = @event.participations.find_by!(user: alice)

    other_event = Event.create!(name: "Друзья 2026", organizer: create_user)
    other_event.join(alice)
    other_event.join(create_user)
    other_event.draw!

    assert_difference("Participation.count", -1) do
      assert_no_difference("Wish.count") do
        assert_no_difference("User.count") do
          @event.remove_participant!(alice_participation)
        end
      end
    end

    assert_not Participation.exists?(alice_participation.id)
    assert_not_includes @event.users.reload, alice
    assert alice.reload.persisted?
    assert wish.reload.persisted?
    assert_includes other_event.users.reload, alice
    assert other_event.reload.drawn?
  end

  test "remove_participant! запрещает удаление организатора" do
    organizer_participation = @event.participations.find_by!(user: @organizer)

    assert_no_difference("Participation.count") do
      error = assert_raises(Event::RemoveParticipantError) do
        @event.remove_participant!(organizer_participation)
      end
      assert_equal "Нельзя удалить организатора игры", error.message
    end
  end

  test "remove_participant! запрещает удаление участника после жеребьёвки" do
    alice = create_user
    @event.join(alice)
    @event.join(create_user)
    @event.draw!
    alice_participation = @event.participations.find_by!(user: alice)

    assert_no_difference("Participation.count") do
      error = assert_raises(Event::RemoveParticipantError) do
        @event.remove_participant!(alice_participation)
      end
      assert_equal "Нельзя удалить участника после проведения жеребьёвки", error.message
    end
  end

  test "remove_participant! запрещает удаление при наличии назначений даже в статусе waiting" do
    alice = create_user
    bob = create_user
    @event.join(alice)
    @event.join(bob)
    alice_participation = @event.participations.find_by!(user: alice)
    bob_participation = @event.participations.find_by!(user: bob)
    Assignment.create!(santa_participation: alice_participation, giftee_participation: bob_participation)

    assert_not @event.before_draw?
    assert_no_difference("Participation.count") do
      assert_raises(Event::RemoveParticipantError) do
        @event.remove_participant!(alice_participation)
      end
    end
  end

  test "remove_participant! отклоняет участие из другой игры" do
    other_event = Event.create!(name: "Соседняя игра", organizer: create_user)
    stranger = create_user
    other_event.join(stranger)
    stranger_participation = other_event.participations.find_by!(user: stranger)

    assert_no_difference("Participation.count") do
      assert_raises(Event::RemoveParticipantError) do
        @event.remove_participant!(stranger_participation)
      end
    end
  end

  test "leave! позволяет обычному участнику покинуть игру до жеребьёвки" do
    alice = create_user
    wish = alice.wishes.create!(title: "Термос")
    @event.join(alice)
    alice_participation = @event.participations.find_by!(user: alice)

    other_event = Event.create!(name: "Команда 2026", organizer: create_user)
    other_event.join(alice)
    other_event.join(create_user)
    other_event.draw!

    assert_difference("Participation.count", -1) do
      assert_no_difference("Wish.count") do
        assert_no_difference("User.count") do
          @event.leave!(alice)
        end
      end
    end

    assert_not Participation.exists?(alice_participation.id)
    assert_not_includes @event.users.reload, alice
    assert alice.reload.persisted?
    assert wish.reload.persisted?
    assert_includes other_event.users.reload, alice
  end

  test "leave! запрещает выход организатору" do
    assert_no_difference("Participation.count") do
      error = assert_raises(Event::RemoveParticipantError) do
        @event.leave!(@organizer)
      end
      assert_equal "Организатор не может покинуть игру", error.message
    end
  end

  test "leave! запрещает выход после жеребьёвки или при наличии назначений" do
    alice = create_user
    bob = create_user
    @event.join(alice)
    @event.join(bob)
    @event.draw!

    assert_no_difference("Participation.count") do
      error = assert_raises(Event::RemoveParticipantError) do
        @event.leave!(alice)
      end
      assert_equal "Нельзя покинуть игру после проведения жеребьёвки", error.message
    end
  end
end
