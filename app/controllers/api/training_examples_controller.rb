# frozen_string_literal: true

class Api::TrainingExamplesController < Api::BaseController
  def index
    render :index, locals: { examples: TrainingExample.labeled.includes(:search_keyword).order(:id) }
  end
end
