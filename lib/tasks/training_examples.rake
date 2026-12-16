# frozen_string_literal: true

namespace :training_examples do
  desc "Copy active listing labels into training_examples - safe to rerun, titles already present are skipped"
  task backfill: :environment do
    puts "Added #{TrainingExampleBackfiller.backfill} training examples"
  end

  desc "Collect new candidate titles as pending examples, then label up to LIMIT (default 50) of them via the configured LLM"
  task label: :environment do
    TrainingExampleLabelJob.perform_now ENV.fetch("LIMIT", "50").to_i
  end
end
