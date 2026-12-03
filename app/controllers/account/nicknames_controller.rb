module Account
  class NicknamesController < ApplicationController
    before_action :authenticate_user!

    def edit
      @user = current_user
    end

    def update
      @user = User.find(current_user.id)

      if @user.update(nickname_params)
        redirect_to edit_account_nickname_path, notice: "Никнейм успешно обновлён", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    rescue ActiveRecord::RecordNotUnique
      @user.errors.add(:nickname, "уже занят другим пользователем")
      render :edit, status: :unprocessable_entity
    end

    private

    def nickname_params
      params.require(:user).permit(:nickname)
    end
  end
end
