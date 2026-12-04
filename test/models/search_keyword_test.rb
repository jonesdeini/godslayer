# frozen_string_literal: true

require "test_helper"

class SearchKeywordTest < ActiveSupport::TestCase
  test "requires a phrase" do
    refute SearchKeyword.new.valid?
  end

  test "phrase must be unique" do
    SearchKeyword.create! phrase: "totally unique test phrase"

    duplicate = SearchKeyword.new phrase: "totally unique test phrase"

    refute duplicate.valid?
  end

  test "phrase can't change once saved, so anything pointing at a keyword keeps meaning the same query" do
    keyword = SearchKeyword.create! phrase: "permanent test phrase"

    assert_raises(ActiveRecord::ReadonlyAttributeError) { keyword.phrase = "rewritten" }
  end
end
