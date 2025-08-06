module Opensearch
  class Base
    attr_reader :ammo

    def initialize(client: OpenSearchClient)
      @ammo = Opensearch::Ammo.new(client)
    end
  end
end
