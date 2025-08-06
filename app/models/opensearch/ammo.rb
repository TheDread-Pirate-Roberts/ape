module Opensearch
  class Ammo
    def initialize(client)
      @client = client
      @index = "ammo_sales"
    end

    def search(query = nil)      
      response = @client.search(index: @index, body: query)
      response['hits']['hits']
    rescue => e
      log_error("Failed to search ammo sales", e)
      []
    end

    def mean_price_by_caliber(caliber, sold_date)
      query = {
        "query" => {
          "bool" => {
            "must" => [
              { "term" => { "caliber.keyword" => caliber }},
              { "range" => { "soldDate" => { "gte" => "#{sold_date}T00:00:00", "lte" => "#{sold_date}T23:59:59" }}}
            ]
          }
        },
        "aggs" => {
          "mean_price" => {
            "avg" => {
              "field" => "price"
            }
          },
          "total_sales" => {
            "value_count" => {
              "field" => "price"
            }
          },
          "price_per_round_stats" => {
            "scripted_metric" => {
              "init_script" => "state.total_price = 0.0; state.total_rounds = 0;",
              "map_script" => "state.total_price += doc['price'].value; state.total_rounds += doc['roundCount'].value;",
              "combine_script" => "return state;",
              "reduce_script" => "double total_price = 0.0; double total_rounds = 0.0; for (state in states) { if (state != null) { total_price += state.total_price; total_rounds += state.total_rounds; } } return total_rounds > 0 ? total_price / total_rounds : 0.0;"
            }
          }
        },
        "size" => 0
      }

      response = @client.search(index: @index, body: query)

      {
        caliber: caliber,
        sold_date: sold_date,
        mean_price: response['aggregations']['mean_price']['value'],
        total_sales: response['aggregations']['total_sales']['value'],
        price_per_round: response['aggregations']['price_per_round_stats']['value']
      }
    rescue => e
      log_error("Failed to calculate mean price", e)
      { caliber: caliber, sold_date: sold_date, mean_price: nil, total_sales: 0, price_per_round: nil }
    end

    def mean_price_by_caliber_range(caliber, start_date, end_date)
      query = {
        "query" => {
          "bool" => {
            "must" => [
              { "term" => { "caliber.keyword" => caliber }},
              { "range" => { "soldDate" => { "gte" => "#{start_date}T00:00:00", "lte" => "#{end_date}T23:59:59" }}}
            ]
          }
        },
        "aggs" => {
          "mean_price" => {
            "avg" => {
              "field" => "price"
            }
          },
          "total_sales" => {
            "value_count" => {
              "field" => "price"
            }
          },
          "price_per_round_stats" => {
            "scripted_metric" => {
              "init_script" => "state.total_price = 0.0; state.total_rounds = 0;",
              "map_script" => "state.total_price += doc['price'].value; state.total_rounds += doc['roundCount'].value;",
              "combine_script" => "return state;",
              "reduce_script" => "double total_price = 0.0; double total_rounds = 0.0; for (state in states) { if (state != null) { total_price += state.total_price; total_rounds += state.total_rounds; } } return total_rounds > 0 ? total_price / total_rounds : 0.0;"
            }
          },
          "daily_stats" => {
            "date_histogram" => {
              "field" => "soldDate",
              "calendar_interval" => "day",
              "format" => "yyyy-MM-dd"
            },
            "aggs" => {
              "daily_mean_price" => {
                "avg" => {
                  "field" => "price"
                }
              },
              "daily_sales_count" => {
                "value_count" => {
                  "field" => "price"
                }
              },
              "daily_price_per_round" => {
                "scripted_metric" => {
                  "init_script" => "state.total_price = 0.0; state.total_rounds = 0;",
                  "map_script" => "state.total_price += doc['price'].value; state.total_rounds += doc['roundCount'].value;",
                  "combine_script" => "return state;",
                  "reduce_script" => "double total_price = 0.0; double total_rounds = 0.0; for (state in states) { if (state != null) { total_price += state.total_price; total_rounds += state.total_rounds; } } return total_rounds > 0 ? total_price / total_rounds : 0.0;"
                }
              }
            }
          }
        },
        "size" => 0
      }

      response = @client.search(index: @index, body: query)

      {
        caliber: caliber,
        start_date: start_date,
        end_date: end_date,
        mean_price: response['aggregations']['mean_price']['value'],
        total_sales: response['aggregations']['total_sales']['value'],
        price_per_round: response['aggregations']['price_per_round_stats']['value'],
        daily_stats: response['aggregations']['daily_stats']['buckets'].map do |bucket|
          {
            date: bucket['key_as_string'],
            mean_price: bucket['daily_mean_price']['value'],
            sales_count: bucket['daily_sales_count']['value'],
            price_per_round: bucket['daily_price_per_round']['value']
          }
        end
      }
    rescue => e
      log_error("Failed to calculate mean price range", e)
      { caliber: caliber, start_date: start_date, end_date: end_date, mean_price: nil, total_sales: 0, price_per_round: nil, daily_stats: [] }
    end

    private

    def log_error(message, error)
      Rails.logger.error "❌ #{message}: #{error.message}"
    end
  end
end