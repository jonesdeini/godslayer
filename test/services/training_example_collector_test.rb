# frozen_string_literal: true

require "test_helper"

class TrainingExampleCollectorTest < ActiveSupport::TestCase
  def candidate(title, keywords: [ search_keywords(:one) ])
    candidate = ListingCandidate.create!(
      ebay_item_id: "v1|#{SecureRandom.hex 6}|0", title:, raw_summary: {},
      first_seen_at: Time.current, last_seen_at: Time.current
    )
    keywords.each { |search_keyword| CandidateSearchKeyword.create! listing_candidate: candidate, search_keyword: }
    candidate
  end

  test "turns a candidate's title into a pending example on its keyword" do
    candidate "Dell PowerEdge R730xd Server"

    assert_equal 1, TrainingExampleCollector.collect

    example = TrainingExample.find_by! text: "Dell PowerEdge R730xd Server"
    assert_nil example.label
    assert_nil example.labeler
    assert_equal search_keywords(:one), example.search_keyword
  end

  test "is safe to rerun, adding only titles that arrived since" do
    candidate "First Title"
    assert_equal 1, TrainingExampleCollector.collect
    assert_equal 0, TrainingExampleCollector.collect

    candidate "Swept Later Title"
    assert_equal 1, TrainingExampleCollector.collect
  end

  test "leaves a title that already has an example alone, labeled or not" do
    TrainingExample.create! text: "Already Labeled", label: "part", labeler: "human", search_keyword: search_keywords(:two)
    candidate "Already Labeled"

    assert_equal 0, TrainingExampleCollector.collect
    assert_equal "part", TrainingExample.find_by!(text: "Already Labeled").label
  end

  test "collects a title shared by several candidates once" do
    candidate "Reseller Duplicate Title"
    candidate "Reseller Duplicate Title"

    assert_equal 1, TrainingExampleCollector.collect
  end

  test "attributes the example to the candidate's active keyword with the lowest id" do
    first, second = [ search_keywords(:one), search_keywords(:two) ].sort_by(&:id)
    candidate "Matched By Several", keywords: [ second, search_keywords(:retired), first ]

    TrainingExampleCollector.collect

    assert_equal first, TrainingExample.find_by!(text: "Matched By Several").search_keyword
  end

  test "a title shared by candidates on different keywords goes to the lowest active keyword id among them" do
    first, second = [ search_keywords(:one), search_keywords(:two) ].sort_by(&:id)
    candidate "Shared Across Keywords", keywords: [ second ]
    candidate "Shared Across Keywords", keywords: [ first ]

    TrainingExampleCollector.collect

    assert_equal first, TrainingExample.find_by!(text: "Shared Across Keywords").search_keyword
  end

  test "skips candidates only retired keywords matched" do
    candidate "Retired Keyword Only", keywords: [ search_keywords(:retired) ]

    assert_equal 0, TrainingExampleCollector.collect
  end
end
