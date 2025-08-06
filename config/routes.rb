Rails.application.routes.draw do
  post "search/query", to: "search#search"
  get "search/mean_price", to: "search#mean_price"
  get "search/mean_price_range", to: "search#mean_price_range"
end
