# frozen_string_literal: true

class CreateTrainingExamples < ActiveRecord::Migration[8.1]
  def change
    create_table :training_examples do |t|
      t.string :text, null: false, index: { unique: true }
      t.string :label, null: false
      t.string :labeler, null: false
      t.references :search_keyword, null: false, foreign_key: true

      t.timestamps
    end
  end
end
