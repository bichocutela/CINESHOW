import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

from backend import server
from backend.catalog import Source


class CatalogSnapshotTests(unittest.TestCase):
    def test_empty_provider_response_preserves_snapshot_and_its_timestamp(self):
        previous = Source("xonados", "2", "https://www.xonados.com/", "Título", "novela")
        adapter = Mock()
        adapter.home.side_effect = [[previous], []]
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(server, "DB", str(Path(directory) / "catalog.sqlite3")):
                with patch.object(server, "adapter", return_value=adapter):
                    self.assertEqual(server.sync_one("xonados"), ("xonados", None))
                    before = server.catalog()
                    self.assertEqual(server.sync_one("xonados"), ("xonados", "ValueError"))
                    self.assertEqual(server.catalog(), before)
                    self.assertEqual(adapter.close.call_count, 2)
