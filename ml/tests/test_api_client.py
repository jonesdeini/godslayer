from unittest.mock import Mock, patch

from godslayer_ml.api_client import (
    fetch_listing,
    fetch_training_examples,
    post_determination,
    post_title_classifier_model,
)


def test_fetch_listing_gets_the_listing_by_id_from_the_configured_base_url():
    response = Mock(status_code=200)
    response.json.return_value = {"id": 42, "title": "A server"}
    response.raise_for_status.return_value = None

    with patch("godslayer_ml.api_client.requests.get", return_value=response) as get:
        listing = fetch_listing(42, "http://api.example.com")

    get.assert_called_once_with("http://api.example.com/api/listings/42", timeout=30)
    assert listing == {"id": 42, "title": "A server"}


def test_fetch_training_examples_gets_all_examples_from_the_configured_base_url(training_examples):
    response = Mock(status_code=200)
    response.json.return_value = training_examples
    response.raise_for_status.return_value = None

    with patch("godslayer_ml.api_client.requests.get", return_value=response) as get:
        examples = fetch_training_examples("http://api.example.com")

    get.assert_called_once_with("http://api.example.com/api/training_examples", timeout=30)
    assert examples == training_examples


def test_post_determination_posts_to_the_listings_nested_endpoint():
    response = Mock(status_code=201)
    response.json.return_value = {"id": 1, "field": "ram", "verdict": "mismatch"}
    response.raise_for_status.return_value = None

    with patch("godslayer_ml.api_client.requests.post", return_value=response) as post:
        result = post_determination(
            42,
            "http://api.example.com",
            field="ram",
            verdict="mismatch",
            claimed_value=16,
            claimed_unit="GB",
            photo_value=32,
            photo_unit="GB",
            listing_image_id=7,
        )

    post.assert_called_once_with(
        "http://api.example.com/api/listings/42/determinations",
        json={
            "determination": {
                "field": "ram",
                "verdict": "mismatch",
                "claimed_value": 16,
                "claimed_unit": "GB",
                "photo_value": 32,
                "photo_unit": "GB",
                "listing_image_id": 7,
            }
        },
        timeout=30,
    )
    assert result == {"id": 1, "field": "ram", "verdict": "mismatch"}


def test_post_title_classifier_model_posts_to_the_title_classifier_models_endpoint():
    response = Mock(status_code=201)
    response.json.return_value = {"id": 1, "version": "v1"}
    response.raise_for_status.return_value = None

    with patch("godslayer_ml.api_client.requests.post", return_value=response) as post:
        result = post_title_classifier_model(
            "http://api.example.com",
            vocabulary={"server": 0},
            idf=[1.2],
            coef=[0.5],
            intercept=0.1,
            classes=["computer", "part"],
            version="v1",
        )

    post.assert_called_once_with(
        "http://api.example.com/api/title_classifier_models",
        json={
            "title_classifier_model": {
                "vocabulary": {"server": 0},
                "idf": [1.2],
                "coef": [0.5],
                "intercept": 0.1,
                "classes": ["computer", "part"],
                "version": "v1",
            }
        },
        timeout=30,
    )
    assert result == {"id": 1, "version": "v1"}
