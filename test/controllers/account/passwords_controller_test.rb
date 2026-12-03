require "test_helper"

module Account
  class PasswordsControllerTest < ActionDispatch::IntegrationTest
    setup do
      @user = create(:user, nickname: "pass_santa", email: "pass@example.com", password: "password123")
    end

    test "unauthenticated user is redirected from edit and update" do
      get edit_account_password_path
      assert_redirected_to new_user_session_path

      patch account_password_path, params: {
        user: { current_password: "password123", password: "newpassword123", password_confirmation: "newpassword123" }
      }
      assert_redirected_to new_user_session_path
      assert @user.reload.valid_password?("password123")
    end

    test "edit page renders dedicated password form without nickname or email fields" do
      sign_in @user
      get edit_account_password_path
      assert_response :success

      assert_select "form[action=?]", account_password_path do
        assert_select "input[name='user[current_password]']"
        assert_select "input[name='user[password]']"
        assert_select "input[name='user[password_confirmation]']"
        assert_select "input[name='user[nickname]']", count: 0
        assert_select "input[name='user[email]']", count: 0
      end
    end

    test "logged-in user can update password and remains signed in" do
      sign_in @user
      patch account_password_path, params: {
        user: {
          current_password: "password123",
          password: "new_secret_password",
          password_confirmation: "new_secret_password"
        }
      }

      assert_redirected_to edit_account_password_path
      assert_response :see_other
      assert_equal "Пароль успешно обновлён", flash[:notice]

      @user.reload
      assert @user.valid_password?("new_secret_password")
      assert_not @user.valid_password?("password123")

      # Session stays active after password change
      get events_path
      assert_response :success
    end

    test "rejects blank new password even when current password is valid" do
      sign_in @user
      patch account_password_path, params: {
        user: {
          current_password: "password123",
          password: "",
          password_confirmation: ""
        }
      }

      assert_response :unprocessable_entity
      assert_select ".field-error"
      assert @user.reload.valid_password?("password123")
    end

    test "rejects mismatched confirmation, short password, and wrong current password" do
      sign_in @user

      patch account_password_path, params: {
        user: { current_password: "password123", password: "new_password", password_confirmation: "different" }
      }
      assert_response :unprocessable_entity
      assert_select ".field-error"
      assert @user.reload.valid_password?("password123")

      patch account_password_path, params: {
        user: { current_password: "password123", password: "123", password_confirmation: "123" }
      }
      assert_response :unprocessable_entity
      assert_select ".field-error"
      assert @user.reload.valid_password?("password123")

      patch account_password_path, params: {
        user: { current_password: "wrong", password: "new_password", password_confirmation: "new_password" }
      }
      assert_response :unprocessable_entity
      assert_select ".field-error"
      assert @user.reload.valid_password?("password123")
    end
  end
end
