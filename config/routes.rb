Rails.application.routes.draw do
  mount ActionCable.server => "/cable"

  resources :wishes
  devise_for :users, path: ''

  namespace :account do
    resource :nickname, only: %i[edit update]
    resource :email, only: %i[edit update]
    resource :password, only: %i[edit update]
  end

  resources :events, only: %i[index show new create destroy] do
    post :draw, on: :member
    delete :leave, on: :member
    resources :participations, only: :destroy
  end
  resources :wish_reservations, only: %i[create destroy]
  get  "join/:code", to: "joins#show",   as: :join
  post "join/:code", to: "joins#create"
  resources :assignments, only: :show do
    resources :messages, only: :create
  end
  resources :participations, only: :show do
    resources :messages, only: :create
  end

  root 'home#index'
end