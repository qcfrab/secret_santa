require "test_helper"

module Account
  class NicknamesControllerTest < ActionDispatch::IntegrationTest
    setup do
      @user = create(:user, nickname: "old_santa", email: "santa@example.com", password: "password123")
      @other_user = create(:user, nickname: "OtherElf", email: "elf@example.com", password: "password123")
    end

    test "unauthenticated user is redirected from edit and update" do
      get edit_account_nickname_path
      assert_redirected_to new_user_session_path

      patch account_nickname_path, params: { user: { nickname: "new_santa" } }
      assert_redirected_to new_user_session_path
      assert_equal "old_santa", @user.reload.nickname
    end

    test "header dropdown renders nickname menu with separated danger delete option and confirmation modal" do
      sign_in @user
      get root_path
      assert_response :success

      assert_select ".user-dropdown" do
        assert_select "button.user-dropdown-trigger", text: /old_santa/
        assert_select ".user-dropdown-menu" do
          assert_select "a.user-dropdown-item[href=?]", edit_account_nickname_path, text: "Изменить никнейм"
          assert_select "a.user-dropdown-item[href=?]", edit_account_email_path, text: "Изменить почту"
          assert_select "a.user-dropdown-item[href=?]", edit_account_password_path, text: "Изменить пароль"
          assert_select ".user-dropdown-divider"
          assert_select "button.user-dropdown-item.user-dropdown-danger", text: "Удалить аккаунт"
        end
        assert_select "dialog#delete-account-modal.modal-dialog" do
          assert_select "button", text: "Отменить"
          assert_select "form.button_to[action=?]", user_registration_path do
            assert_select "button.btn.btn-danger.btn-sm", text: "Удалить"
          end
        end
      end
    end

    test "edit page renders separate nickname form without email or password fields" do
      sign_in @user
      get edit_account_nickname_path
      assert_response :success

      assert_select "form[action=?]", account_nickname_path do
        assert_select "input[name='user[nickname]']"
        assert_select "input[name='user[email]']", count: 0
        assert_select "input[name='user[password]']", count: 0
        assert_select "input[name='user[current_password]']", count: 0
      end
    end

    test "logged-in user can update nickname without password and sign in with new nickname or email" do
      sign_in @user
      patch account_nickname_path, params: { user: { nickname: "New_Santa_2026" } }

      assert_redirected_to edit_account_nickname_path
      assert_response :see_other
      assert_equal "Никнейм успешно обновлён", flash[:notice]
      assert_equal "New_Santa_2026", @user.reload.nickname

      delete destroy_user_session_path

      post user_session_path, params: { user: { login: "old_santa", password: "password123" } }
      assert_response :unprocessable_entity

      post user_session_path, params: { user: { login: "new_santa_2026", password: "password123" } }
      assert_redirected_to root_path
      delete destroy_user_session_path

      post user_session_path, params: { user: { login: "santa@example.com", password: "password123" } }
      assert_redirected_to root_path
    end

    test "rejects duplicate nickname case-insensitively" do
      sign_in @user
      patch account_nickname_path, params: { user: { nickname: "otherelf" } }

      assert_response :unprocessable_entity
      assert_select ".field-error", text: "уже занят другим пользователем"
      assert_equal "old_santa", @user.reload.nickname
    end

    test "rejects Russian characters and invalid symbols while keeping navbar nickname intact" do
      sign_in @user

      [ "Тайный_Санта", "santa!", "bad nick", "a", "a" * 31, "" ].each do |invalid_nickname|
        patch account_nickname_path, params: { user: { nickname: invalid_nickname } }

        assert_response :unprocessable_entity
        assert_select ".field-error"
        assert_select "button.user-dropdown-trigger", text: /old_santa/
        assert_equal "old_santa", @user.reload.nickname
      end
    end

    test "unpermitted email or password parameters are ignored" do
      sign_in @user
      patch account_nickname_path, params: {
        user: {
          nickname: "valid_nick",
          email: "hacked@example.com",
          password: "hackedpassword",
          password_confirmation: "hackedpassword"
        }
      }

      assert_redirected_to edit_account_nickname_path
      @user.reload
      assert_equal "valid_nick", @user.nickname
      assert_equal "santa@example.com", @user.email
      assert @user.valid_password?("password123")
    end
  end
end
