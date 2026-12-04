# Training example fixtures

`training_examples.json.gz` and `training_example_predictions.json.gz` match
`GET /api/training_examples`'s shape: gzipped JSON arrays of rows with
`text`, `label`, and `labeler`. `training_examples.json.gz` also carries
`search_keyword_phrase` - the phrase of the one search keyword the example
is attributed to - so training's identity-token exclusion (see
`training/identity_tokens.py`) exercises real data, not a hand-picked
stand-in list. `training_example_predictions.json.gz` doesn't need it -
held-out predictions run against raw, uncleaned text. Gzipped so the real
titles don't render in a PR diff or show up in GitHub code search - not for
repo size, since git already compresses stored blobs to about the same size
gzip does.

Both are a real, disjoint, stratified snapshot pulled from production's
labels (2026-11-12) - not handwritten or synthetic.
`training_examples.json.gz` holds 457 rows (382 computer / 75 part) for
training; `training_example_predictions.json.gz` holds 12 held out (6/6) for
the "does it generalize to unseen titles" check, with no text overlap
between the two. `labeler` is `gemini-3.1-flash-lite` throughout - the real
labeling model, not a fixture marker.

Converted (2026-11-30) from the original `listing_labels`-shaped snapshot,
same rows: `title` became `text`, `model` became `labeler`, and each row's
list of matched keyword phrases became the single phrase it's attributed
to, by the same rule the Rails backfill uses (a retired bare Dell keyword
resolves to its active successor, then active keywords first, then lowest
id).

These fixtures test the Rails response format, training, export, and real
held-out predictions - a real snapshot, not a live benchmark. Resample from
`GET /api/training_examples` if a new failure mode shows up that this
snapshot doesn't represent, not on a schedule just because the table grew.
