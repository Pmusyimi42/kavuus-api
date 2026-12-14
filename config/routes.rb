Rails.application.routes.draw do
  namespace :api do
    resource :session, only: [ :create, :destroy ], controller: "sessions"
    get "csrf", to: "csrf#show"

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
        to: "leadership#history"

    get "contributions", to: "contributions#index"

    get "fines", to: "fines#index"

    get "payments", to: "payments#index"

    get "credit", to: "credits#show"

    get "payments/received", to: "received_payments#index"
  end

  root to: "rails/health#show"
  get "up" => "rails/health#show", as: :rails_health_check
end
