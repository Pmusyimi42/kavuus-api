Rails.application.routes.draw do
  get "session/new", to: "sessions#new", as: :new_session

  resource :session
  resources :passwords, param: :token, only: %i[new create edit update]

  namespace :api do
    resource :session, only: [ :create, :destroy ], controller: "sessions"

    resources :membership_applications, only: [ :create ]
    resources :membership_activations, only: [ :create ]

    get "membership_applications",
        to: "membership_application_reviews#index"

    post "membership_applications/:id/review",
        to: "membership_application_reviews#create"

    get "leadership", to: "leadership#index"

    post "leadership/appointments",
        to: "leadership_appointments#create"

    get "leadership/appointments/history",
        to: "leadership_appointments#history"
  end
  root to: "rails/health#show"
  get "up" => "rails/health#show", as: :rails_health_check
end
