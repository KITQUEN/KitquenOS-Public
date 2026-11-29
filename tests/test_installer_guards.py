import importlib.util, pathlib, unittest
from unittest.mock import patch

spec=importlib.util.spec_from_file_location('backend',pathlib.Path(__file__).parents[1]/'installer/backend.py')
backend=importlib.util.module_from_spec(spec); spec.loader.exec_module(backend)

class InstallerGuards(unittest.TestCase):
    def request(self): return {'disk':'/dev/sda','confirmation':'/dev/sda','username':'tester','hostname':'kitos','password':'test-only-example'}
    def disk(self): return {'path':'/dev/sda','type':'disk','size':64*1024**3,'ro':False,'mountpoints':[None]}
    def validate(self,request,disk,signatures=b'{"signatures":[]}'):
        with patch.object(backend.os,'geteuid',return_value=0,create=True), patch.object(backend.pathlib.Path,'exists',return_value=True), patch.object(backend.pathlib.Path,'read_text',return_value='archisobasedir=arch'), patch.object(backend,'disks',return_value=[disk]), patch.object(backend.subprocess,'check_output',return_value=signatures):
            return backend.validate(request)
    def test_empty_disk_accepted(self): self.assertEqual(self.validate(self.request(),self.disk())[0],'/dev/sda')
    def test_partitioned_disk_rejected(self):
        disk=self.disk(); disk['children']=[{'path':'/dev/sda1'}]
        with self.assertRaises(ValueError): self.validate(self.request(),disk)
    def test_mounted_disk_rejected(self):
        disk=self.disk(); disk['mountpoints']=['/home']
        with self.assertRaises(ValueError): self.validate(self.request(),disk)
    def test_signatures_rejected(self):
        with self.assertRaises(ValueError): self.validate(self.request(),self.disk(),b'{"signatures":[{"type":"ext4"}]}')
    def test_unconfirmed_disk_rejected(self):
        req=self.request(); req['confirmation']=''
        with self.assertRaises(ValueError): self.validate(req,self.disk())
    def test_password_newline_rejected(self):
        req=self.request(); req['password']='example\nroot:injected'
        with self.assertRaises(ValueError): self.validate(req,self.disk())
    def test_reserved_account_rejected(self):
        for user in ['root','live','bad;command','../path']:
            req=self.request(); req['username']=user
            with self.assertRaises(ValueError): self.validate(req,self.disk())
    def test_small_or_readonly_disk_rejected(self):
        for update in [{'size':1024**3},{'ro':True}]:
            disk=self.disk(); disk.update(update)
            with self.assertRaises(ValueError): self.validate(self.request(),disk)

if __name__=='__main__': unittest.main()
