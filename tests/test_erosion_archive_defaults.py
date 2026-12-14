"""Static regression checks for Erosion's archive extraction configuration.

These checks inspect upstream source; they do not execute Erosion or prove a
write outside the extraction directory. The test is expected to fail until
all path-confinement flags are enabled by default.
"""
from pathlib import Path
import os
import re
import unittest


SOURCE_ROOT = Path(os.environ["EROSION_SOURCE_DIR"])
COMPRESSION = SOURCE_ROOT / "Erosion/Libraries/CompressionWrapper/Compression.swift"
HEADER = SOURCE_ROOT / "Erosion/Libraries/libarchive/archive.h"


class ArchiveExtractionDefaults(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.swift = COMPRESSION.read_text(encoding="utf-8")
        cls.header = HEADER.read_text(encoding="utf-8")

    def test_default_options_enable_parent_traversal_protection(self):
        match = re.search(
            r"options:\s*ArchiveOptions\s*=\s*\[(.*?)\]",
            self.swift,
            re.DOTALL,
        )
        self.assertIsNotNone(match, "Could not locate extract() default options")
        self.assertIn(".secureNoDotDot", match.group(1),
                      "Default extraction must reject '..' path components")

    def test_default_options_reject_absolute_paths(self):
        match = re.search(
            r"options:\s*ArchiveOptions\s*=\s*\[(.*?)\]",
            self.swift,
            re.DOTALL,
        )
        self.assertIsNotNone(match, "Could not locate extract() default options")
        self.assertIn(".rejectAbsolutePaths", match.group(1),
                      "Default extraction must reject absolute archive paths")

    def test_default_options_protect_against_symlink_redirection(self):
        match = re.search(
            r"options:\s*ArchiveOptions\s*=\s*\[(.*?)\]",
            self.swift,
            re.DOTALL,
        )
        self.assertIsNotNone(match, "Could not locate extract() default options")
        self.assertIn(".secureSymlinks", match.group(1),
                      "Default extraction must guard against symlink redirection")

    def test_wrapper_passes_selected_flags_to_libarchive(self):
        self.assertIn("archive_write_disk_set_options(ext, flags)", self.swift)

    def test_vendored_header_declares_libarchive_version(self):
        self.assertRegex(self.header, r"#define\s+ARCHIVE_VERSION_NUMBER\s+\d+")


    def test_project_links_sdk_provided_libarchive(self):
        project = SOURCE_ROOT / "Erosion.xcodeproj/project.pbxproj"
        text = project.read_text(encoding="utf-8")
        self.assertIn("libarchive.tbd", text)
        self.assertIn("iPhoneOS26.2.sdk/usr/lib/libarchive.tbd", text)


if __name__ == "__main__":
    unittest.main(verbosity=2)
