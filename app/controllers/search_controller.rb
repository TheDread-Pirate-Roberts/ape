class SearchController < ApplicationController
  def search
    query = build_search_query(search_params)
    @ammo = @opensearch.ammo.search(query)
    render json: @ammo
  end

  def mean_price
    result = @opensearch.ammo.mean_price_by_caliber(mean_price_params[:caliber], mean_price_params[:sold_date])
    render json: result
  end

  def mean_price_range
    end_date = mean_price_range_params[:end_date] || Date.current
    days_back = mean_price_range_params[:days_back]&.to_i || 30
    start_date = calculate_start_date(end_date, days_back)

    result = @opensearch.ammo.mean_price_by_caliber_range(
      mean_price_range_params[:caliber], 
      start_date.to_s, 
      end_date.to_s
    )
    render json: result
  end

  private

  def search_params
    params.require(:search).permit(
      :roundCount,
      :caseType,
      :caliber,
      :inStoreOrOnline,
      :bulletType,
      :manufacturer,
      :price,
      :state
    )
  end

  def mean_price_params
    params.permit(:caliber, :sold_date)
  end

  def mean_price_range_params
    params.permit(:caliber, :end_date, :days_back)
  end

  def calculate_start_date(end_date, days_back)
    end_date.to_date - days_back.days
  end

  def build_search_query(search_params)
    must_conditions = build_must_conditions(search_params)
    
    {
      "query" => {
        "bool" => {
          "must" => must_conditions
        }
      }
    }
  end

  def build_must_conditions(search_params)
    search_params.compact_blank.map do |key, value|
      build_term_condition(key, value)
    end
  end

  def build_term_condition(key, value)
    if numeric_field?(key)
      { "term" => { key => value.to_i } }
    else
      { "term" => { "#{key}.keyword" => value } }
    end
  end

  def numeric_field?(key)
    %w[roundCount price].include?(key)
  end
end
