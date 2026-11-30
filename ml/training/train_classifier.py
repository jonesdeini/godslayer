import logging
import os
import uuid

import pandas as pd
from dotenv import load_dotenv
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import classification_report
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline

from godslayer_ml.api_client import fetch_training_examples, post_title_classifier_model
from training.identity_tokens import extract_identity_tokens

logger = logging.getLogger(__name__)


def build_pipeline(identity_tokens: set[str] | None = None) -> Pipeline:
    """identity_tokens are search-identity words (model numbers, brand/family
    names) excluded from the learned vocabulary - they identify which machine
    a result concerns, not whether it's the machine or an accessory, so
    letting the model learn from them risks tying the verdict to which
    search surfaced a result rather than to its actual content. Applied
    globally, the same way to every title: TfidfVectorizer only supports one
    fixed stop-word list for the whole corpus, and excluding a word from
    some titles but not others (e.g. only the ones whose own matched keyword
    happened to spell it out) lets it leak back in through the rest -
    inconsistent across rows is just as broken as not excluding it at all."""
    return Pipeline(
        [
            ("tfidf", TfidfVectorizer(stop_words=list(identity_tokens) if identity_tokens else None)),
            ("clf", LogisticRegression()),
        ]
    )


def collect_identity_tokens(examples: pd.DataFrame) -> set[str]:
    """Union of identity tokens across the search_keyword phrase of every
    training example. Search keywords are permanent once saved, so a
    retired keyword's phrase still arrives with the examples it produced
    and keeps its tokens excluded."""
    tokens: set[str] = set()
    for phrase in examples["search_keyword_phrase"]:
        tokens |= extract_identity_tokens([phrase])
    return tokens


def train(examples: pd.DataFrame) -> Pipeline:
    identity_tokens = collect_identity_tokens(examples)
    x_train, x_test, y_train, y_test = train_test_split(
        examples["text"], examples["label"], test_size=0.2, random_state=0, stratify=examples["label"]
    )

    pipeline = build_pipeline(identity_tokens)
    pipeline.fit(x_train, y_train)

    print(classification_report(y_test, pipeline.predict(x_test)))

    return pipeline


def export_weights(pipeline: Pipeline, version: str) -> dict:
    """The learned numbers behind a fitted pipeline, as plain JSON-able data."""
    tfidf = pipeline.named_steps["tfidf"]
    clf = pipeline.named_steps["clf"]

    return {
        "vocabulary": {word: int(index) for word, index in tfidf.vocabulary_.items()},
        "idf": tfidf.idf_.tolist(),
        "coef": clf.coef_[0].tolist(),
        "intercept": float(clf.intercept_[0]),
        "classes": clf.classes_.tolist(),
        "version": version,
    }


def main() -> None:
    load_dotenv()
    logging.basicConfig(level=logging.INFO)

    api_base_url = os.environ.get("GODSLAYER_API_URL", "http://localhost:3000")
    examples = pd.DataFrame(fetch_training_examples(api_base_url))

    pipeline = train(examples)
    weights = export_weights(pipeline, version=str(uuid.uuid4()))
    model = post_title_classifier_model(api_base_url, **weights)
    logger.info("Posted trained model version=%s (id=%s) to %s", weights["version"], model["id"], api_base_url)


if __name__ == "__main__":
    main()
