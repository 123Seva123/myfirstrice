import importlib.util
import sys
import unittest
from contextlib import nullcontext
from pathlib import Path
from unittest.mock import MagicMock, patch

sys.dont_write_bytecode = True
SCRIPT = Path(__file__).resolve().parents[1] / "quickshell/scripts/updates.py"
spec = importlib.util.spec_from_file_location("updates", SCRIPT)
updates = importlib.util.module_from_spec(spec)
spec.loader.exec_module(updates)


class UpdateMenuTests(unittest.TestCase):
    def menu(self, keys, size=(24, 80)):
        screen = MagicMock()
        screen.getmaxyx.return_value = size
        screen.getch.side_effect = keys
        with patch.object(updates.curses, "curs_set"), patch.object(updates.curses, "has_colors", return_value=False):
            return updates.update_menu(screen)

    def test_enter_defaults_to_no(self):
        self.assertFalse(self.menu([10]))

    def test_up_then_enter_confirms(self):
        self.assertTrue(self.menu([updates.curses.KEY_UP, 10]))

    def test_down_then_enter_confirms(self):
        self.assertTrue(self.menu([updates.curses.KEY_DOWN, 13]))

    def test_two_arrows_return_to_no(self):
        self.assertFalse(self.menu([updates.curses.KEY_UP, updates.curses.KEY_DOWN, 10]))

    def test_escape_and_ctrl_c_cancel(self):
        for key in (27, 3, ord("q")):
            with self.subTest(key=key):
                self.assertFalse(self.menu([updates.curses.KEY_UP, key]))

    def test_resize_preserves_selection(self):
        self.assertTrue(self.menu([updates.curses.KEY_UP, updates.curses.KEY_RESIZE, 10]))

    def test_small_window_does_not_confirm(self):
        self.assertFalse(self.menu([updates.curses.KEY_UP, 10, 27], (6, 20)))

    def test_keyboard_interrupt_cancels(self):
        with patch.object(updates.curses, "wrapper", side_effect=KeyboardInterrupt):
            self.assertFalse(updates.confirm_system_update())

    def test_cancel_does_not_start_commands_or_check_network(self):
        with patch.object(updates, "with_lock", return_value=nullcontext()), \
                patch.object(updates.sys.stdin, "isatty", return_value=True), \
                patch.object(updates.sys.stdout, "isatty", return_value=True), \
                patch.object(updates, "confirm_system_update", return_value=False), \
                patch.object(updates, "run") as run, \
                patch.object(updates, "check") as check:
            self.assertEqual(updates.main(["system"]), 0)
            run.assert_not_called()
            check.assert_not_called()

    def test_confirmation_keeps_package_manager_interactive(self):
        with patch.object(updates.sys.stdin, "isatty", return_value=True), \
                patch.object(updates.sys.stdout, "isatty", return_value=True), \
                patch.object(updates, "confirm_system_update", return_value=True), \
                patch.object(updates.shutil, "which", return_value="/usr/bin/yay"), \
                patch.object(updates, "run") as run, \
                patch("builtins.input", return_value=""), patch("builtins.print"):
            run.return_value.returncode = 0
            self.assertEqual(updates.system_update(), 0)
            run.assert_called_once_with(["/usr/bin/yay", "-Syu"], interactive=True, timeout=3600)

    def test_non_terminal_refuses_update(self):
        with patch.object(updates.sys.stdin, "isatty", return_value=False), \
                patch.object(updates, "run") as run, patch("builtins.print"):
            self.assertEqual(updates.system_update(), 2)
            run.assert_not_called()


if __name__ == "__main__":
    unittest.main()
