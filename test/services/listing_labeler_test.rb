# frozen_string_literal: true

require "test_helper"

class ListingLabelerTest < ActiveSupport::TestCase
  include Sentry::TestHelper

  def create_listing(ebay_item_id)
    Listing.create!(
      ebay_item_id:,
      title: "Test Listing #{ebay_item_id}",
      price: 10.00,
      currency: "USD",
      url: "https://sandbox.ebay.com/itm/#{ebay_item_id}",
      first_seen_at: Time.current,
      last_seen_at: Time.current,
      raw: {}
    )
  end

  setup { setup_sentry_test }
  teardown { teardown_sentry_test }

  test "labels unlabeled listings with the client's verdict and model" do
    client = Llm::FakeClient.new "computer"
    listing = create_listing "v1|labeler-test-1|0"
    already_labeled = create_listing "v1|labeler-test-2|0"
    ListingLabelWriter.write listing: already_labeled, label: "part", model: "earlier-model"

    ListingLabeler.new(client:).label_all limit: 10

    assert_equal [ listing.title ], client.classified_titles
    assert_equal "computer", listing.reload.active_label.label
    assert_equal "fake-model", listing.active_label.model
    assert_equal "part", already_labeled.reload.active_label.label
  end

  test "labels no more than the limit" do
    client = Llm::FakeClient.new "computer", "computer"
    3.times { |i| create_listing "v1|labeler-limit-#{i}|0" }

    ListingLabeler.new(client:).label_all limit: 2

    assert_equal 2, client.classified_titles.size
  end

  test "force relabels listings that already have a label" do
    client = Llm::FakeClient.new "part"
    listing = create_listing "v1|labeler-test-3|0"
    ListingLabelWriter.write listing:, label: "computer", model: "earlier-model"

    ListingLabeler.new(client:).label_all limit: 10, force: true

    assert_equal "part", listing.reload.active_label.label
  end

  test "a failure for one listing is reported and does not stop the rest" do
    client = Llm::FakeClient.new RuntimeError.new("boom"), "computer"
    failed = create_listing "v1|labeler-test-4|0"
    labeled = create_listing "v1|labeler-test-5|0"

    assert_nothing_raised { ListingLabeler.new(client:).label_all limit: 10 }

    assert_nil failed.reload.active_label
    assert_equal "computer", labeled.reload.active_label.label
    assert_equal 1, sentry_events.size
  end

  test "a quota error stops the run instead of failing every remaining listing" do
    client = Llm::FakeClient.new "computer", Llm::QuotaExceededError.new("quota")
    labeled = create_listing "v1|labeler-test-6|0"
    stopped_at = create_listing "v1|labeler-test-7|0"
    never_tried = create_listing "v1|labeler-test-8|0"

    assert_raises(Llm::QuotaExceededError) { ListingLabeler.new(client:).label_all limit: 10 }

    assert_equal [ labeled.title, stopped_at.title ], client.classified_titles
    assert_equal "computer", labeled.reload.active_label.label
    assert_nil stopped_at.reload.active_label
    assert_nil never_tried.reload.active_label
    assert_empty sentry_events
  end
end
