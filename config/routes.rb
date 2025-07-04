Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/*
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest

  # Defines the root path route ("/")
  root "auctions#upload"
  
  resources :auctions, only: [:index] do
    collection do
      get 'upload'
      post 'process_file'
    end
  end
  
  # API endpoints
  namespace :api do
    namespace :v1 do
      resources :auctions, only: [:index, :create]
    end
  end
end
