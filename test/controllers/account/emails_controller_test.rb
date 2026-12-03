require "test_helper"

module Account
  class EmailsControllerTest < ActionDispatch::IntegrationTest
    setup do
      @user = create(:user, nickname: "santa_user", email: "old@example.com", password: "password123")
      @other_user = create(:user, nickname: "other_user", email: "taken@example.com", password: "password123")
    end

    test "unauthenticated user is redirected from edit and update" do
      get edit_account_email_path
      assert_redirected_to new_user_session_path

      patch account_email_path, params: { user: { email: "new@example.com", current_password: "password123" } }
      assert_redirected_to new_user_session_path
      assert_equal "old@example.com", @user.reload.email
    end

    test "edit page renders separate email form without nickname or new password fields" do
      sign_in @user
      get edit_account_email_path
      assert_response :success

      assert_select "form[action=?]", account_email_path do
        assert_select "input[name='user[email]']"
        assert_select "input[name='user[current_password]']"
        assert_select "input[name='user[nickname]']", count: 0
        assert_select "input[name='user[password]']", count: 0
      end
    end

    test "logged-in user can update email with valid current password" do
      sign_in @user
      patch account_email_path, params: {
        user: { email: "NewMail@example.com", current_password: "password123" }
      }

      assert_redirected_to edit_account_email_path
      assert_response :see_other
      assert_equal "Электронная почта успешно обновлена", flash[:notice]
      assert_equal "newmail@example.com", @user.reload.email

      delete destroy_user_session_path
      post user_session_path, params: { user: { login: "newmail@example.com", password: "password123" } }
      assert_redirected_to root_path
    end

    test "rejects email update when current password is invalid or blank" do
      sign_in @user

      patch account_email_path, params: { user: { email: "new@example.com", current_password: "wrong" } }
      assert_response :unprocessable_entity
      assert_select ".field-error"
      assert_equal "old@example.com", @user.reload.email

      patch account_email_path, params: { user: { email: "new@example.com", current_password: "" } }
      assert_response :unprocessable_entity
      assert_select ".field-error"
      assert_equal "old@example.com", @user.reload.email
    end

    test "rejects invalid or duplicate email" do
      sign_in @user

      [ "not-an-email", "", "taken@example.com", "TAKEN@example.com" ].each do |bad_email|
        patch account_email_path, params: { user: { email: bad_email, current_password: "password123" } }
        assert_response :unprocessable_entity
        assert_select ".field-error"
        assert_equal "old@example.com", @user.reload.email
      end
    end

    test "unpermitted nickname or password parameters are ignored" do
      sign_in @user
      patch account_email_path, params: {
        user: {
          email: "updated@example.com",
          current_password: "password123",
          nickname: "hijacked",
          password: "newpassword"
        }
      }

      assert_redirected_to edit_account_email_path
      @user.reload
      assert_equal "updated@example.com", @user.email
      assert_equal "santa_user", @user.nickname
      assert @user.valid_password?("password123")
    end
  end
end
