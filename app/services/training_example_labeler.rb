# frozen_string_literal: true

class TrainingExampleLabeler
  def self.label_pending(limit:)
    new.label_pending limit:
  end

  def initialize(client: Llm::Client)
    @client = client
    @skipped_ids = []
  end

  def label_pending(limit:)
    limit.times do
      example = next_pending
      break unless example

      label example
    end
  end

  private

  attr_reader :client, :skipped_ids

  def next_pending
    search_keyword = emptiest_keyword
    queue.where(search_keyword:).order(:id).first if search_keyword
  end

  def emptiest_keyword
    SearchKeyword.where(active: true)
                 .where(id: queue.select(:search_keyword_id))
                 .left_joins(:training_examples)
                 .group(:id)
                 .order(TrainingExample.arel_table[:label].count, :id)
                 .first
  end

  def queue
    TrainingExample.pending.where.not id: skipped_ids
  end

  def label(example)
    example.update! label: client.label_title(example.text), labeler: client.model
  rescue Llm::QuotaExceededError
    raise
  rescue StandardError => e
    skipped_ids << example.id
    Sentry.capture_exception e
    Rails.logger.error "TrainingExampleLabeler: failed for training example #{example.id}: #{e.class}: #{e.message}"
  end
end
