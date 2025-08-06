require "opensearch-ruby"

OpenSearchClient = OpenSearch::Client.new(
  hosts: "http://192.168.0.75:9200",
  transport_options: { request: { timeout: 10 } }
)

puts "✅ OpenSearch client initialized!"
