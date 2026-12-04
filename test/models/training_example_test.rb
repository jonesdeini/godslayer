# frozen_string_literal: true

require "test_helper"

class TrainingExampleTest < ActiveSupport::TestCase
  def build_example(**attributes)
    TrainingExample.new(
      text: "Dell PowerEdge R730xd 2x E5-2680 v4 128GB",
      label: "computer",
      labeler: "gemini-3.1-flash-lite",
      search_keyword: search_keywords(:one),
      **attributes
    )
  end

  test "is valid with text, a known label, a labeler, and a keyword" do
    assert build_example.valid?
  end

  test "requires text" do
    example = build_example text: ""

    assert_not example.valid?
    assert_includes example.errors[:text], "can't be blank"
  end

  test "requires a label in the known set" do
    example = build_example label: "surely_not"

    assert_not example.valid?
    assert_includes example.errors[:label], "is not included in the list"
  end

  test "requires a labeler" do
    example = build_example labeler: nil

    assert_not example.valid?
    assert_includes example.errors[:labeler], "can't be blank"
  end

  test "requires a search keyword" do
    example = build_example search_keyword: nil

    assert_not example.valid?
    assert_includes example.errors[:search_keyword], "must exist"
  end

  test "holds one example per text" do
    build_example.save!
    duplicate = build_example label: "part"

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:text], "has already been taken"
  end

  test "the database enforces one example per text even past validations" do
    build_example.save!

    assert_raises(ActiveRecord::RecordNotUnique) { build_example.save! validate: false }
  end
end
