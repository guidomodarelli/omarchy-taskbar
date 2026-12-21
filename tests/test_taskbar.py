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
    def run_widget(self, test_file, environment):
        with tempfile.TemporaryDirectory() as directory:
            config = Path(directory)
            for module in ("Commons", "Ui"):
                (config / module).symlink_to(SHELL / module)
            (config / "Taskbar").symlink_to(PLUGIN)
            shutil.copyfile(TESTS / test_file, config / "shell.qml")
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
        return events[0]

    @unittest.skipUnless(
        os.environ.get("OMARCHY_TASKBAR_TEST_RESTORE") == "1",
        "La prueba de restauración necesita una sesión de prueba de Hyprland",
    )
    def test_restore_window(self):
        event = self.run_widget("window_restore_test.qml", os.environ.copy())
        self.assertEqual(event["destination"], event["origin"])
        self.assertTrue(event["sameButton"])

    def test_native_pointer(self):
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
        event = self.run_widget("window_button_test.qml", environment)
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
        self.assertEqual(
            event["minimized"],
            {
                "tooltip": "Restaurar Terminal 2",
                "name": "Restaurar Terminal 2",
                "focused": False,
                "registered": True,
            },
        )
        self.assertEqual(event["afterRestoreClick"], "")
        self.assertEqual(event["restoredName"], "Terminal 2")
        self.assertTrue(event["longTitle"].startswith("Inicio"))
        self.assertTrue(event["longTitle"].endswith("Final"))
        self.assertEqual(event["longTitle"].count("…"), 1)
        self.assertEqual(event["afterClose"], "")
        self.assertTrue(event["detached"])
        self.assertEqual(event["clicks"], 2)
