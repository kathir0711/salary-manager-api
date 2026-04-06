Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      resources :employees do
        collection do
          get :insights
          get :filters
        end
      end
    end
  end
end
