#!/usr/bin/env python3
"""Static source checks for the archived BlobSwap AppState audit.

These checks verify that the documented patterns exist in the archived snapshot.
They do NOT execute iOS security-scoped APIs and are NOT runtime reproduction.
"""
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
SNAPSHOT = ROOT / "inspection/blobswap-source/blobswap-commit-99d8e2e2f38c52ab5a96fd56082b70538ab7870b/blobswap"
APP_STATE = (SNAPSHOT / "helpers/AppState.swift").read_text()
CONTENT_VIEW = (SNAPSHOT / "views/app/ContentView.swift").read_text()
SETTINGS_VIEW = (SNAPSHOT / "views/app/SettingsView.swift").read_text()


class AppStateSourceAudit(unittest.TestCase):
    def test_valid_computed_property_consumes_token(self):
        self.assertRegex(
            APP_STATE,
            r"var valid\s*:\s*Bool\s*\{\s*\(sandbox_extension_consume\(token\)",
        )

    def test_views_evaluate_valid_during_rendering(self):
        self.assertIn("!state.valid", CONTENT_VIEW)
        self.assertGreaterEqual(SETTINGS_VIEW.count("state.valid"), 2)

    def test_carrier_access_start_is_not_tracked_as_owned_state(self):
        self.assertIn("url.startAccessingSecurityScopedResource()", APP_STATE)
        # Snapshot has no carrier URL property retained for balanced stop.
        self.assertNotRegex(APP_STATE, r"@Published\s+var\s+carrier_url\s*:")
        clear_body = APP_STATE.split("func clear_carrier()", 1)[1].split("\n    }", 1)[0]
        self.assertNotIn("stopAccessingSecurityScopedResource", clear_body)

    def test_poster_access_start_result_is_ignored(self):
        self.assertIn("_ = url.startAccessingSecurityScopedResource()", APP_STATE)
        append_body = APP_STATE.split("func append_poster_file", 1)[1].split(
            "func remove_poster_files", 1
        )[0]
        self.assertIn("poster_files.append(url)", append_body)
        self.assertNotRegex(
            append_body,
            r"guard\s+url\.startAccessingSecurityScopedResource\(\)",
        )


if __name__ == "__main__":
    unittest.main(verbosity=2)
