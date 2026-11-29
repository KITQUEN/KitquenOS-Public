import pathlib,runpy,tempfile,unittest
from unittest.mock import patch

ROOT=pathlib.Path(__file__).resolve().parents[1]
search=runpy.run_path(str(ROOT/'scripts/spotlight-files'))['search']
actions=runpy.run_path(str(ROOT/'scripts/shell-action'))

class SpotlightFiles(unittest.TestCase):
    def test_filename_search_skips_hidden_and_symlink_targets(self):
        with tempfile.TemporaryDirectory() as tmp:
            home=pathlib.Path(tmp)/'home';home.mkdir();(home/'Documents').mkdir();(home/'.cache').mkdir()
            target=home/'Documents'/'Raport końcowy.txt';target.write_text('example')
            (home/'.cache'/'Raport tajny.txt').write_text('hidden')
            outside=pathlib.Path(tmp)/'Raport zewnętrzny.txt';outside.write_text('outside')
            try:(home/'Raport link.txt').symlink_to(outside)
            except OSError:pass
            result=search('RAPORT',home,budget=2)
            self.assertEqual([r['path'] for r in result],[str(target)])
            self.assertEqual(result[0]['detail'],str(target.relative_to(home)))
            self.assertEqual(search('r',home),[])
            self.assertEqual(search('raport',home,budget=0),[])

    def test_open_file_uses_arguments_and_stays_inside_home(self):
        with tempfile.TemporaryDirectory() as tmp:
            home=pathlib.Path(tmp)/'home';home.mkdir();target=home/'report; example.txt';target.write_text('example')
            outside=pathlib.Path(tmp)/'outside.txt';outside.write_text('outside')
            calls=[]
            with patch.object(pathlib.Path,'home',return_value=home),patch.dict(actions['main'].__globals__,{'run':calls.append}):
                actions['main'](['open-file',str(target)])
                self.assertEqual(calls,[['kitos-launch','xdg-open',str(target)]])
                with self.assertRaises(ValueError):actions['main'](['open-file',str(outside)])

if __name__=='__main__':unittest.main()
