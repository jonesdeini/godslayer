# frozen_string_literal: true

require "test_helper"

class ListingLabelJobTest < ActiveJob::TestCase
  setup do
    ENV["LLM_PROVIDER"] = "anthropic"
    ENV["ANTHROPIC_API_KEY"] = "fake-key"
  end

  teardown do
    ENV.delete "LLM_PROVIDER"
    ENV.delete "ANTHROPIC_API_KEY"
  end

  test "delegates to ListingLabeler with the given limit" do
    2.times do |i|
      Listing.create!(
        ebay_item_id: "v1|label-job-#{i}|0", title: "Test Listing #{i}", price: 10.00, currency: "USD",
        url: "https://www.ebay.com/itm/#{i}", first_seen_at: Time.current, last_seen_at: Time.current, raw: {}
      )
    end
    stub_request(:post, "https://api.anthropic.com/v1/messages")
      .to_return(status: 200, body: { content: [ { type: "text", text: "computer" } ] }.to_json)

    ListingLabelJob.perform_now 1

    assert_requested :post, "https://api.anthropic.com/v1/messages", times: 1
  end

  test "is enqueued on the default queue" do
    ListingLabelJob.perform_later 500

    assert_enqueued_with job: ListingLabelJob, args: [ 500 ], queue: "default"
  end
end
