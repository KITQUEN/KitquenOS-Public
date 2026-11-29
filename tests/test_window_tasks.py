import copy,pathlib,runpy,tempfile,unittest
from unittest.mock import patch,Mock

API=runpy.run_path(str(pathlib.Path(__file__).resolve().parents[1]/'scripts/app-window'))
G=API['main'].__globals__
def window(address='0x1',workspace=1,name='1',pid=123,cls='kitty'):
    return {'address':address,'pid':pid,'class':cls,'initialClass':cls,'title':'Test','mapped':True,'workspace':{'id':workspace,'name':name},'focusHistoryID':0}

class WindowTasks(unittest.TestCase):
    def test_grouping_keeps_minimized_and_unpinned_windows(self):
        windows=[window(),window('0x2',-99,API['MINIMIZED'],124),window('0x3',cls='unlisted'),window('0x4',cls='org.kitos.desktop')]
        tasks=API['groups'](windows,{'address':'0x1'},{'kitty.desktop':{'name':'Terminal','icon':'kitty'}},{'kitty':'kitty.desktop'})
        self.assertEqual(len(tasks),2)
        self.assertEqual((tasks[0]['count'],tasks[0]['minimizedCount'],tasks[0]['active']),(2,1,True))
        self.assertEqual(tasks[1]['id'],'window:unlisted')

    def test_minimize_and_restore_preserve_original_workspace(self):
        with tempfile.TemporaryDirectory() as tmp:
            state=pathlib.Path(tmp)/'state.json';calls=[];w=window(workspace=3,name='3')
            with patch.dict(G,{'STATE':state,'dispatch':lambda name,**args:calls.append((name,args))}),patch.object(G['subprocess'],'run'):
                API['minimize_window'](w,[w])
                self.assertEqual(API['saved']()['0x1']['workspace'],'3')
                hidden=copy.deepcopy(w);hidden['workspace']={'id':-99,'name':API['MINIMIZED']}
                API['restore_window'](hidden,[hidden])
                self.assertEqual(calls[1][1]['workspace'],'3')
                self.assertEqual(calls[-1],('focus',{'window':'address:0x1'}))
                self.assertEqual(API['saved'](),{})

    def test_activation_restores_existing_window_without_launching(self):
        with tempfile.TemporaryDirectory() as tmp:
            hidden=window(workspace=-99,name=API['MINIMIZED']);restored=[]
            with patch.dict(G,{'STATE':pathlib.Path(tmp)/'state.json','read':lambda command:[hidden] if command=='clients' else {},'metadata':lambda:({'kitty.desktop':{'name':'Terminal','icon':'kitty'}},{'kitty':'kitty.desktop'}),'restore_window':lambda w,ws:restored.append(w['address'])}),patch.object(G['subprocess'],'Popen',side_effect=AssertionError('Duplicate application launched')):
                API['main'](['activate','kitty.desktop'])
            self.assertEqual(restored,['0x1'])

if __name__=='__main__':unittest.main()
