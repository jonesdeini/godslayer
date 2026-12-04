# frozen_string_literal: true

class TrainingExampleBackfiller
  SQL = <<~SQL.freeze
    WITH successors (retired_phrase, active_phrase) AS (
      VALUES ('r630', '(r630,"r 630") (dell,poweredge)'),
             ('r730', '(r730,"r 730") (dell,poweredge)'),
             ('r640', '(r640,"r 640") (dell,poweredge)'),
             ('r740', '(r740,"r 740") (dell,poweredge)')
    ),
    resolved AS (
      SELECT listing_search_keywords.listing_id,
             COALESCE(successor.id, search_keywords.id) AS search_keyword_id,
             COALESCE(successor.active, search_keywords.active) AS active
      FROM listing_search_keywords
      JOIN search_keywords ON search_keywords.id = listing_search_keywords.search_keyword_id
      LEFT JOIN successors ON successors.retired_phrase = search_keywords.phrase
      LEFT JOIN search_keywords successor ON successor.phrase = successors.active_phrase
    ),
    chosen AS (
      SELECT DISTINCT ON (listing_id) listing_id, search_keyword_id
      FROM resolved
      ORDER BY listing_id, active DESC, search_keyword_id
    )
    INSERT INTO training_examples (text, label, labeler, search_keyword_id, created_at, updated_at)
    SELECT DISTINCT ON (listings.title)
           listings.title, listing_labels.label, listing_labels.model, chosen.search_keyword_id,
           listing_labels.created_at, listing_labels.created_at
    FROM listing_labels
    JOIN listings ON listings.id = listing_labels.listing_id
    JOIN chosen ON chosen.listing_id = listings.id
    WHERE listing_labels.active
    ORDER BY listings.title, listing_labels.created_at
    ON CONFLICT (text) DO NOTHING
  SQL

  def self.backfill
    new.backfill
  end

  def backfill
    TrainingExample.connection.execute(SQL).cmd_tuples
  end
end
