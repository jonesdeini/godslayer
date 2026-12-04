# frozen_string_literal: true

namespace :training_examples do
  desc "Copy active listing labels into training_examples - safe to rerun, titles already present are skipped"
  task backfill: :environment do
    puts "Added #{TrainingExampleBackfiller.backfill} training examples"
  end
end
