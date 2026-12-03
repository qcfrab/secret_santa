module Account
  class PasswordsController < ApplicationController
    before_action :authenticate_user!

    def edit
      @user = current_user
      @minimum_password_length = User.password_length.min
    end

    def update
      @user = User.find(current_user.id)
      @minimum_password_length = User.password_length.min

      submitted_params = password_params
      if submitted_params[:password].blank?
        unless @user.valid_password?(submitted_params[:current_password])
          @user.errors.add(:current_password, submitted_params[:current_password].blank? ? :blank : :invalid)
        end
        @user.errors.add(:password, :blank)
        return render :edit, status: :unprocessable_entity
      end

      submitted_params = submitted_params.merge(password_confirmation: "") if submitted_params[:password_confirmation].nil?

      if @user.update_with_password(submitted_params)
        bypass_sign_in(@user)
        redirect_to edit_account_password_path, notice: "Пароль успешно обновлён", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def password_params
      params.require(:user).permit(:current_password, :password, :password_confirmation)
    end
  end
end
