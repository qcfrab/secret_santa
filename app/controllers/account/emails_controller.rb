module Account
  class EmailsController < ApplicationController
    before_action :authenticate_user!

    def edit
      @user = current_user
    end

    def update
      @user = User.find(current_user.id)

      if @user.update_with_password(email_params)
        bypass_sign_in(@user)
        redirect_to edit_account_email_path, notice: "Электронная почта успешно обновлена", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    rescue ActiveRecord::RecordNotUnique
      @user.errors.add(:email, :taken)
      render :edit, status: :unprocessable_entity
    end

    private

    def email_params
      params.require(:user).permit(:email, :current_password)
    end
  end
end
