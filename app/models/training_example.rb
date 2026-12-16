# frozen_string_literal: true

class TrainingExample < ApplicationRecord
  LABELS = %w[computer part].freeze

  belongs_to :search_keyword

  scope :pending, -> { where label: nil }
  scope :labeled, -> { where.not label: nil }

  validates :text, presence: true, uniqueness: true
  validates :label, inclusion: { in: LABELS }, allow_nil: true
  validates :labeler, presence: true, if: :label?
end
