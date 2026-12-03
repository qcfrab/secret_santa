# test/system/secret_santa_system_test.rb
require "application_system_test_case"

class SecretSantaSystemTest < ApplicationSystemTestCase
  test "completes an end-to-end browser journey from event creation to name drawing" do
    organizer = create(:user)
    alice     = create(:user)
    bob       = create(:user)

    # 1. Sign in as organizer
    sign_in organizer
    visit root_path

    # 2. Create Event
    visit new_event_path
    fill_in "Название", with: "New Year Bash 2027"
    fill_in "Описание", with: "Secret gift exchange"
    fill_in "Бюджет подарка, ₽", with: "2500"
    click_on "Создать игру"

    assert_text "Игра создана"
    assert_text "New Year Bash 2027"
    event = Event.last

    # 3. Add personal wish
    visit new_wish_path
    fill_in "Название подарка", with: "Board game 'Catan'"
    fill_in "Описание (цвет, размер, пожелания)", with: "Base set with 5-6 player expansion"
    click_on "Сохранить желание"

    assert_text "Желание добавлено"
    assert_text "Board game 'Catan'"

    # 4. Friends join via invite URL
    sign_in alice
    visit join_path(code: event.invite_code)
    click_on "Участвовать"
    assert_text "Вы в игре!"

    sign_in bob
    visit join_path(code: event.invite_code)
    click_on "Участвовать"
    assert_text "Вы в игре!"

    # 5. Organizer triggers draw
    sign_in organizer
    visit event_path(event)
    assert_text "Участников: 3"
    click_on "🎲 Провести жеребьёвку"

    assert_text "Жеребьёвка проведена"
    assert event.reload.drawn?
  end

  test "organizer can open delete confirmation modal, cancel it, and then delete the game" do
    organizer = create(:user)
    event = create(:event, organizer: organizer, name: "Event to Delete")

    sign_in organizer
    visit event_path(event)

    assert_button "Удалить игру"
    click_on "Удалить игру"

    assert_text "Вы уверены, что хотите удалить игру? Это действие нельзя отменить."
    assert_button "Отмена"
    assert_button "Удалить"

    click_on "Отмена"
    assert Event.exists?(event.id)

    click_on "Удалить игру"
    within "#delete-modal" do
      click_on "Удалить"
    end

    assert_text "Игра удалена"
    assert_current_path events_path
    assert_not Event.exists?(event.id)
  end

  test "organizer can confirm and remove a participant before the draw" do
    organizer = create(:user, nickname: "admin_user")
    alice = create(:user, nickname: "alice_user")
    bob = create(:user, nickname: "bob_user")
    event = create(:event, organizer: organizer, name: "Office Party")
    event.join(alice)
    event.join(bob)
    alice_participation = event.participations.find_by!(user: alice)
    alice_wish = create(:wish, user: alice, title: "Книга")

    sign_in organizer
    visit event_path(event)

    assert_text "Участников: 3"
    assert_text "alice_user"
    assert_text "bob_user"

    within "#remove_modal_participation_#{alice_participation.id}" do
      assert_text "Вы уверены, что хотите удалить участника alice_user из игры?"
      click_on "Отмена"
    end
    assert Participation.exists?(alice_participation.id)

    within "#remove_modal_participation_#{alice_participation.id}" do
      click_on "Удалить"
    end

    assert_text "Участник alice_user удалён из игры"
    assert_text "Участников: 2"
    within ".participants-list" do
      assert_no_text "alice_user"
      assert_text "bob_user"
    end
    assert_not Participation.exists?(alice_participation.id)
    assert alice_wish.reload.persisted?
  end

  test "non-admin participant can confirm and leave an event before the draw" do
    organizer = create(:user, nickname: "host_user")
    alice = create(:user, nickname: "leaving_alice")
    bob = create(:user, nickname: "staying_bob")
    event = create(:event, organizer: organizer, name: "Holiday Exchange")
    event.join(alice)
    event.join(bob)
    alice_participation = event.participations.find_by!(user: alice)
    alice_wish = create(:wish, user: alice, title: "Кофемолка")

    sign_in alice
    visit event_path(event)

    assert_button "Покинуть игру"
    click_on "Покинуть игру"

    within "#leave-modal" do
      assert_text "Вы уверены, что хотите покинуть игру «Holiday Exchange»?"
      click_on "Отмена"
    end
    assert Participation.exists?(alice_participation.id)

    within "#leave-modal" do
      click_on "Покинуть"
    end

    assert_text "Вы покинули игру «Holiday Exchange»"
    assert_current_path events_path
    assert_text "У вас пока нет активных игр"
    assert_no_selector ".events-grid"
    assert_not Participation.exists?(alice_participation.id)
    assert alice_wish.reload.persisted?
    assert_equal 2, event.reload.participations.count
  end

  test "user can update nickname, email, password via navbar dropdown and delete account with confirmation" do
    user = create(:user, nickname: "initial_nick", email: "initial@example.com", password: "password123")

    sign_in user
    visit root_path

    # 1. Change nickname via header dropdown
    within ".nav-user .user-dropdown" do
      assert_button "initial_nick"
      click_on "Изменить никнейм"
    end
    assert_current_path edit_account_nickname_path
    assert_text "Текущий никнейм: initial_nick"

    fill_in "Новый никнейм", with: "РусскийНик"
    click_on "Сохранить никнейм"
    assert_text "может содержать только латинские буквы, цифры и знак подчеркивания"
    assert_equal "initial_nick", user.reload.nickname

    fill_in "Новый никнейм", with: "updated_santa_77"
    click_on "Сохранить никнейм"
    assert_text "Никнейм успешно обновлён"
    assert_equal "updated_santa_77", user.reload.nickname

    # 2. Change email via header dropdown
    within ".nav-user .user-dropdown" do
      click_on "Изменить почту"
    end
    assert_current_path edit_account_email_path
    fill_in "Новая электронная почта", with: "updated_mail@example.com"
    fill_in "Текущий пароль", with: "password123"
    click_on "Сохранить почту"
    assert_text "Электронная почта успешно обновлена"
    assert_equal "updated_mail@example.com", user.reload.email

    # 3. Change password via header dropdown
    within ".nav-user .user-dropdown" do
      click_on "Изменить пароль"
    end
    assert_current_path edit_account_password_path
    fill_in "Текущий пароль", with: "password123"
    fill_in "Новый пароль", with: "newpassword456"
    fill_in "Подтверждение нового пароля", with: "newpassword456"
    click_on "Обновить пароль"
    assert_text "Пароль успешно обновлён"
    assert user.reload.valid_password?("newpassword456")

    # 4. Sign out and sign back in with updated nickname and new password
    within ".nav-user" do
      click_on "Выйти"
    end
    visit new_user_session_path
    fill_in "Электронная почта или никнейм", with: "UPDATED_SANTA_77"
    fill_in "Пароль", with: "newpassword456"
    click_button "Войти"
    assert_text "Вход выполнен успешно."

    # 5. Delete account with confirmation modal (cancel then confirm)
    within "#delete-account-modal" do
      assert_text "Вы уверены, что хотите удалить аккаунт?"
      click_on "Отменить"
    end
    assert User.exists?(user.id)

    within "#delete-account-modal" do
      click_on "Удалить"
    end
    assert_text "Ваш аккаунт успешно удален."
    assert_not User.exists?(user.id)
  end
end
