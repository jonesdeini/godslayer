import gzip
import json
from pathlib import Path

import pytest


@pytest.fixture(scope="module")
def training_examples():
    path = Path(__file__).parent / "fixtures" / "training_examples.json.gz"
    return json.loads(gzip.decompress(path.read_bytes()))
