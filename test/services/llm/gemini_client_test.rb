# frozen_string_literal: true

require "test_helper"

class Llm::GeminiClientTest < ActiveSupport::TestCase
  setup do
    ENV["GEMINI_API_KEY"] = "fake-key"
  end

  teardown do
    ENV.delete "GEMINI_API_KEY"
  end

  test "classifies a title, returning the model's single-word answer" do
    stub_request(:post, "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-flash-lite:generateContent")
      .with(headers: { "x-goog-api-key" => "fake-key" })
      .to_return(status: 200, body: { candidates: [ { content: { parts: [ { text: "computer" } ] } } ] }.to_json)

    assert_equal "computer", Llm::GeminiClient.new(rate_limit_delay_seconds: 0).classify_title("Dell R630 Server 2x E5-2650v4")
  end

  test "raises a clear error instead of parsing an error response as a verdict" do
    stub_request(:post, "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-flash-lite:generateContent")
      .with(headers: { "x-goog-api-key" => "fake-key" })
      .to_return(status: 500, body: { error: { message: "Internal error" } }.to_json)

    error = assert_raises Llm::GeminiClient::RequestError do
      Llm::GeminiClient.new(rate_limit_delay_seconds: 0).classify_title "Dell R630 Server 2x E5-2650v4"
    end
    assert_match "500", error.message
  end

  test "raises a quota error on 429" do
    stub_gemini status: 429, body: file_fixture("gemini_daily_quota_429.json").read

    assert_raises(Llm::QuotaExceededError) { classify }
  end

  private

  def stub_gemini(status:, body:)
    stub_request(:post, "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-flash-lite:generateContent")
      .with(headers: { "x-goog-api-key" => "fake-key" })
      .to_return(status:, body:)
  end

  def classify
    Llm::GeminiClient.new(rate_limit_delay_seconds: 0).classify_title "Dell R630 Server 2x E5-2650v4"
  end
end
