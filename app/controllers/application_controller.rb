class ApplicationController < ActionController::API
  before_action :init

  def init
    @opensearch = Opensearch::Base.new
  end
end
