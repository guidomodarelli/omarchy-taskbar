"""Ejercita el botón con Quickshell y la API de la barra de Omarchy instalada."""

import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

TESTS = Path(__file__).resolve().parent
PLUGIN = TESTS.parent
SHELL = Path(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy")) / "shell"


@unittest.skipUnless(
    SHELL.is_dir() and shutil.which("quickshell"), "Requiere Omarchy y Quickshell"
)
class TaskbarIntegration(unittest.TestCase):
    def test_native_pointer(self):
        with tempfile.TemporaryDirectory() as directory:
            config = Path(directory)
            for module in ("Commons", "Ui"):
                (config / module).symlink_to(SHELL / module)
            (config / "Taskbar").symlink_to(PLUGIN)
            shutil.copyfile(TESTS / "window_button_test.qml", config / "shell.qml")
            environment = dict(
                os.environ,
                QT_QPA_PLATFORM="offscreen",
                QT_QUICK_BACKEND="software",
                QT_QPA_PLATFORMTHEME="",
                QT_STYLE_OVERRIDE="",
                QS_DISABLE_CRASH_HANDLER="1",
            )
            for key in ("HYPRLAND_INSTANCE_SIGNATURE", "WAYLAND_DISPLAY", "DISPLAY"):
                environment.pop(key, None)
            result = subprocess.run(
                ["quickshell", "-p", directory, "--no-color"],
                env=environment,
                check=False,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                timeout=15,
            )
        self.assertEqual(result.returncode, 0, result.stdout)
        events = [
            json.loads(line.split("RESULTADO ", 1)[1])
            for line in result.stdout.splitlines()
            if "RESULTADO " in line
        ]
        self.assertEqual(len(events), 1, result.stdout)
        event = events[0]
        self.assertTrue(event["emptyBar"])
        self.assertTrue(event["registered"])
        self.assertEqual(event["start"], "Editor")
        self.assertEqual(event["locked"], "")
        self.assertEqual(event["hidden"], "")
        self.assertEqual(event["otherPopup"], "")
        self.assertEqual(event["updated"], "Editor ‹b›nuevo‹/b›")
        self.assertEqual(event["afterClick"], "")
        self.assertEqual(event["reentered"], event["updated"])
        self.assertEqual(event["afterExit"], "")
        self.assertTrue(event["longTitle"].startswith("Inicio"))
        self.assertTrue(event["longTitle"].endswith("Final"))
        self.assertEqual(event["longTitle"].count("…"), 1)
        self.assertEqual(event["afterClose"], "")
        self.assertTrue(event["detached"])
        self.assertEqual(event["clicks"], 1)
