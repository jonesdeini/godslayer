# frozen_string_literal: true

class TrainingExample < ApplicationRecord
  LABELS = %w[computer part].freeze

  belongs_to :search_keyword

  validates :text, presence: true, uniqueness: true
  validates :label, inclusion: { in: LABELS }
  validates :labeler, presence: true
end
