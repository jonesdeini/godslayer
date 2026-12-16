# frozen_string_literal: true

require "test_helper"

class TrainingExampleLabelerTest < ActiveSupport::TestCase
  include Sentry::TestHelper

  setup { setup_sentry_test }
  teardown { teardown_sentry_test }

  def pending(text, search_keyword: search_keywords(:one))
    TrainingExample.create! text:, search_keyword:
  end

  def labeled(text, search_keyword: search_keywords(:one))
    TrainingExample.create! text:, search_keyword:, label: "computer", labeler: "earlier-model"
  end

  def label_pending(client, limit: 10)
    TrainingExampleLabeler.new(client:).label_pending limit:
  end

  test "fills in a pending example's label and labeler" do
    example = pending "Dell PowerEdge R730xd Server"

    label_pending Llm::FakeClient.new("computer")

    assert_equal "computer", example.reload.label
    assert_equal "fake-model", example.labeler
  end

  test "never relabels an example that already has a label" do
    labeled "Already Labeled"
    example = pending "Still Pending"
    client = Llm::FakeClient.new "part"

    label_pending client

    assert_equal [ "Still Pending" ], client.labeled_titles
    assert_equal "part", example.reload.label
  end

  test "labels no more than the limit" do
    3.times { |i| pending "Pending #{i}" }
    client = Llm::FakeClient.new "computer", "computer"

    label_pending client, limit: 2

    assert_equal 2, client.labeled_titles.size
    assert_equal 1, TrainingExample.pending.count
  end

  test "starts with the keyword that has the fewest labeled examples" do
    2.times { |i| labeled "Covered #{i}", search_keyword: search_keywords(:one) }
    pending "Covered Keyword Pending", search_keyword: search_keywords(:one)
    pending "Starved Keyword Pending", search_keyword: search_keywords(:two)
    client = Llm::FakeClient.new "computer"

    label_pending client, limit: 1

    assert_equal [ "Starved Keyword Pending" ], client.labeled_titles
  end

  test "fills the emptiest keyword up to the next one's level before moving on" do
    labeled "Ahead 1", search_keyword: search_keywords(:two)
    labeled "Ahead 2", search_keyword: search_keywords(:two)
    3.times { |i| pending "Behind #{i}", search_keyword: search_keywords(:one) }
    pending "Ahead Pending", search_keyword: search_keywords(:two)
    client = Llm::FakeClient.new "computer", "computer"

    label_pending client, limit: 2

    assert_equal [ "Behind 0", "Behind 1" ], client.labeled_titles
  end

  test "alternates between keywords once they're level" do
    2.times { |i| pending "One #{i}", search_keyword: search_keywords(:one) }
    2.times { |i| pending "Two #{i}", search_keyword: search_keywords(:two) }
    client = Llm::FakeClient.new(*[ "computer" ] * 4)

    label_pending client, limit: 4

    keywords = client.labeled_titles.map { |text| TrainingExample.find_by!(text:).search_keyword }
    assert_equal [ search_keywords(:one), search_keywords(:two) ].sort_by(&:id) * 2, keywords
  end

  test "skips pending examples on retired keywords" do
    pending "Retired Keyword Example", search_keyword: search_keywords(:retired)
    client = Llm::FakeClient.new

    label_pending client

    assert_empty client.labeled_titles
  end

  test "a failure leaves that example pending, reports it, and moves on" do
    failed = pending "Times Out"
    other = pending "Works Fine"

    label_pending Llm::FakeClient.new(RuntimeError.new("timeout"), "computer")

    assert_nil failed.reload.label
    assert_equal "computer", other.reload.label
    assert_equal 1, sentry_events.size
  end

  test "doesn't retry an example that already failed in the same run" do
    pending "Always Fails"
    client = Llm::FakeClient.new RuntimeError.new("timeout")

    label_pending client, limit: 5

    assert_equal [ "Always Fails" ], client.labeled_titles
  end

  test "an answer that isn't computer or part leaves the example pending" do
    example = pending "Confusing Title"

    label_pending Llm::FakeClient.new("Computer.")

    assert_nil example.reload.label
    assert_equal 1, sentry_events.size
  end

  test "a quota error stops the run" do
    first = pending "First"
    second = pending "Second"
    third = pending "Third"
    client = Llm::FakeClient.new "computer", Llm::QuotaExceededError.new("quota")

    assert_raises(Llm::QuotaExceededError) { label_pending client }

    assert_equal [ "First", "Second" ], client.labeled_titles
    assert_equal "computer", first.reload.label
    assert_nil second.reload.label
    assert_nil third.reload.label
    assert_empty sentry_events
  end
end
