# frozen_string_literal: true

require "test_helper"

class TrainingExampleBackfillerTest < ActiveSupport::TestCase
  def labeled_listing(title, label: "computer", keywords: [ search_keywords(:one) ], active: true)
    listing = Listing.create!(
      ebay_item_id: "v1|#{title.parameterize}|#{SecureRandom.hex 4}", title:, price: 10.00, currency: "USD",
      url: "https://www.ebay.com/itm/#{title.parameterize}", first_seen_at: Time.current, last_seen_at: Time.current, raw: {}
    )
    keywords.each { |search_keyword| ListingSearchKeyword.create! listing:, search_keyword: }
    listing.listing_labels.create! label:, active:, model: "gemini-3.1-flash-lite"
    listing
  end

  test "copies an active label into a training example" do
    listing = labeled_listing "Dell PowerEdge R730xd Server", label: "computer"

    assert_equal 1, TrainingExampleBackfiller.backfill

    example = TrainingExample.find_by! text: listing.title
    assert_equal "computer", example.label
    assert_equal "gemini-3.1-flash-lite", example.labeler
    assert_equal search_keywords(:one), example.search_keyword
    assert_equal listing.active_label.created_at, example.created_at
  end

  test "ignores inactive labels" do
    labeled_listing "Superseded Label Title", active: false

    assert_equal 0, TrainingExampleBackfiller.backfill
  end

  test "is safe to rerun, adding only labels that arrived since" do
    labeled_listing "First Batch Title"
    assert_equal 1, TrainingExampleBackfiller.backfill
    assert_equal 0, TrainingExampleBackfiller.backfill

    labeled_listing "Labeled Later Title"
    assert_equal 1, TrainingExampleBackfiller.backfill
    assert_equal 2, TrainingExample.count
  end

  test "keeps an existing example's label instead of overwriting it" do
    TrainingExample.create! text: "Already Here", label: "part", labeler: "human", search_keyword: search_keywords(:one)
    labeled_listing "Already Here", label: "computer"

    assert_equal 0, TrainingExampleBackfiller.backfill
    assert_equal "part", TrainingExample.find_by!(text: "Already Here").label
  end

  test "copies a title shared by several listings once" do
    labeled_listing "Reseller Duplicate Title"
    labeled_listing "Reseller Duplicate Title"

    assert_equal 1, TrainingExampleBackfiller.backfill
  end

  test "attributes the example to an active keyword before a retired one" do
    listing = labeled_listing "Matched By Both", keywords: [ search_keywords(:retired), search_keywords(:two) ]

    TrainingExampleBackfiller.backfill

    assert_equal search_keywords(:two), TrainingExample.find_by!(text: listing.title).search_keyword
  end

  test "moves examples from a retired bare Dell keyword to its active OR-group successor" do
    retired = SearchKeyword.create! phrase: "r640", active: false
    successor = SearchKeyword.create! phrase: '(r640,"r 640") (dell,poweredge)', active: true
    listing = labeled_listing "Dell PowerEdge R640 Server", keywords: [ retired ]

    TrainingExampleBackfiller.backfill

    assert_equal successor, TrainingExample.find_by!(text: listing.title).search_keyword
  end

  test "skips a labeled listing with no keyword, since every example needs one" do
    labeled_listing "No Keyword Title", keywords: []

    assert_equal 0, TrainingExampleBackfiller.backfill
  end
end
