import sys
from pyftpdlib.authorizers import DummyAuthorizer
from pyftpdlib.handlers import FTPHandler
from pyftpdlib.servers import FTPServer
authorizer = DummyAuthorizer()
authorizer.add_user('test', 'test', sys.argv[1], perm='elradfmwMT')
FTPHandler.authorizer = authorizer
FTPServer(('127.0.0.1', 2121), FTPHandler).serve_forever()
