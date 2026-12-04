# frozen_string_literal: true

json.array! examples do |example|
  json.text example.text
  json.label example.label
  json.labeler example.labeler
  json.search_keyword_phrase example.search_keyword.phrase
end
