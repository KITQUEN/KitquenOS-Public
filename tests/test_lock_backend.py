import pathlib
import runpy
import unittest
from unittest.mock import patch

ROOT = pathlib.Path(__file__).resolve().parents[1]

class SessionExit(unittest.TestCase):
    def test_lock_entry_point_returns_to_login(self):
        with patch('subprocess.call', return_value=0) as call:
            with self.assertRaises(SystemExit) as result:
                runpy.run_path(str(ROOT/'scripts/lock'), run_name='__main__')
        self.assertEqual(result.exception.code, 0)
        call.assert_called_once_with(['hyprctl', 'dispatch', 'hl.dsp.exit()'])

if __name__ == '__main__':
    unittest.main()
