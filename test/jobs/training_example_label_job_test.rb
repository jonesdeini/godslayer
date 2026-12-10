# frozen_string_literal: true

require "test_helper"

class TrainingExampleLabelJobTest < ActiveJob::TestCase
  setup do
    @original_provider = ENV["LLM_PROVIDER"]
    ENV["LLM_PROVIDER"] = "anthropic"
    ENV["ANTHROPIC_API_KEY"] = "fake-key"
  end

  teardown do
    ENV["LLM_PROVIDER"] = @original_provider
    ENV.delete "ANTHROPIC_API_KEY"
  end

  test "collects new candidate titles, then labels up to the limit through the real Llm::Client" do
    2.times do |i|
      candidate = ListingCandidate.create!(
        ebay_item_id: "v1|label-job-#{i}|0", title: "Test Candidate #{i}", raw_summary: {},
        first_seen_at: Time.current, last_seen_at: Time.current
      )
      CandidateSearchKeyword.create! listing_candidate: candidate, search_keyword: search_keywords(:one)
    end
    stub_request(:post, "https://api.anthropic.com/v1/messages")
      .to_return(status: 200, body: { content: [ { type: "text", text: "computer" } ] }.to_json)

    TrainingExampleLabelJob.perform_now 1

    assert_requested :post, "https://api.anthropic.com/v1/messages", times: 1
    assert_equal 1, TrainingExample.labeled.count
    assert_equal 1, TrainingExample.pending.count
  end

  test "is enqueued on the default queue" do
    TrainingExampleLabelJob.perform_later 500

    assert_enqueued_with job: TrainingExampleLabelJob, args: [ 500 ], queue: "default"
  end
end
