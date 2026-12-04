# frozen_string_literal: true

class TrainingExampleLabelJob < ApplicationJob
  def perform(limit)
    TrainingExampleCollector.collect
    TrainingExampleLabeler.label_pending limit:
  end
end
