# frozen_string_literal: true

class ListingLabelJob < ApplicationJob
  def perform(limit)
    ListingLabeler.label_all limit:
  end
end
