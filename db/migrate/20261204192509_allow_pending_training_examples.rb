# frozen_string_literal: true

class AllowPendingTrainingExamples < ActiveRecord::Migration[8.1]
  def change
    change_column_null :training_examples, :label, true
    change_column_null :training_examples, :labeler, true
  end
end
