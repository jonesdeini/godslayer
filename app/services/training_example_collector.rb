# frozen_string_literal: true

class TrainingExampleCollector
  def self.collect
    new.collect
  end

  def collect
    rows = new_titles.map { |text, search_keyword_id| { text:, search_keyword_id: } }
    return 0 if rows.empty?

    TrainingExample.insert_all(rows, unique_by: :text).length
  end

  private

  def new_titles
    ListingCandidate.joins(:search_keywords)
                    .where(search_keywords: { active: true })
                    .where.not(title: TrainingExample.select(:text))
                    .group(:title)
                    .minimum("search_keywords.id")
  end
end
