# frozen_string_literal: true

require "test_helper"

class Api::TrainingExamplesControllerTest < ActionDispatch::IntegrationTest
  test "returns each training example with its keyword's phrase" do
    TrainingExample.create! text: "Dell PowerEdge R730xd Server", label: "computer",
                            labeler: "gemini-3.1-flash-lite", search_keyword: search_keywords(:one)

    get api_training_examples_path

    assert_response :success
    assert_equal [
      {
        "text" => "Dell PowerEdge R730xd Server",
        "label" => "computer",
        "labeler" => "gemini-3.1-flash-lite",
        "search_keyword_phrase" => "R730xd"
      }
    ], JSON.parse(response.body)
  end

  test "includes examples from retired keywords" do
    TrainingExample.create! text: "Xenon Fan", label: "part", labeler: "gemini-3.1-flash-lite",
                            search_keyword: search_keywords(:retired)

    get api_training_examples_path

    assert_equal [ "Xenon" ], JSON.parse(response.body).map { |row| row["search_keyword_phrase"] }
  end

  test "leaves out pending examples that have no label yet" do
    TrainingExample.create! text: "Pending Title", search_keyword: search_keywords(:one)

    get api_training_examples_path

    assert_equal [], JSON.parse(response.body)
  end
end
