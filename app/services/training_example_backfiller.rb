# frozen_string_literal: true

class TrainingExampleBackfiller
  SUCCESSORS = {
    "r630" => '(r630,"r 630") (dell,poweredge)',
    "r730" => '(r730,"r 730") (dell,poweredge)',
    "r640" => '(r640,"r 640") (dell,poweredge)',
    "r740" => '(r740,"r 740") (dell,poweredge)'
  }.freeze

  def self.backfill
    new.backfill
  end

  def backfill
    rows = new_labels.filter_map { |listing_label| row_for listing_label }
    return 0 if rows.empty?

    TrainingExample.insert_all(rows, unique_by: :text).length
  end

  private

  def new_labels
    ListingLabel.where(active: true)
                .joins(:listing).where.not(listings: { title: TrainingExample.select(:text) })
                .includes(:listing).order(:created_at)
  end

  def row_for(listing_label)
    search_keyword = keyword_for listing_label.listing
    return unless search_keyword

    {
      text: listing_label.listing.title,
      label: listing_label.label,
      labeler: listing_label.model,
      search_keyword_id: search_keyword.id,
      created_at: listing_label.created_at,
      updated_at: listing_label.created_at
    }
  end

  def keyword_for(listing)
    search_keyword = listing.search_keywords.order(active: :desc, id: :asc).first
    return search_keyword if search_keyword.nil? || search_keyword.active?

    SearchKeyword.find_by(phrase: SUCCESSORS[search_keyword.phrase]) || search_keyword
  end
end
