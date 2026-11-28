# frozen_string_literal: true

class ListingLabeler
  def self.label_all(limit:, force: false)
    new.label_all limit:, force:
  end

  def initialize(client: Llm::Client)
    @client = client
  end

  def label_all(limit:, force: false)
    scope = force ? Listing.all : Listing.where.missing(:listing_labels)
    scope.order(:id).limit(limit).each { |listing| label listing }
  end

  private

  attr_reader :client

  def label(listing)
    verdict = client.classify_title listing.title
    ListingLabelWriter.write listing:, label: verdict, model: client.model
  rescue Llm::QuotaExceededError
    raise
  rescue StandardError => e
    Sentry.capture_exception e
    Rails.logger.error "ListingLabeler: failed for listing #{listing.id}: #{e.class}: #{e.message}"
  end
end
