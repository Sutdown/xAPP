"""本地预览静态服务（带访问日志）。

监听 0.0.0.0，方便同一局域网内的手机访问；每条请求都会打印
客户端 IP + 路径 + 状态码，用于排查"手机打不开"这类网络问题。

    python tools/preview_server.py [port]
"""

import os
import sys
import time
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'build', 'web')


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def log_message(self, fmt, *args):
        ip = self.client_address[0]
        tag = 'LOCAL' if ip.startswith('127.') else 'REMOTE'
        sys.stdout.write('[%s] %-6s %-15s %s\n' % (
            time.strftime('%H:%M:%S'), tag, ip, fmt % args))
        sys.stdout.flush()

    def do_GET(self):
        # 屏蔽 service worker：本地预览时它会把旧版本资源缓存住，
        # 导致重新 build 后页面还是老样子。返回 404 后浏览器不注册 SW，
        # 配合 no-store 每次都能拿到最新产物。
        if self.path.split('?')[0].endswith('flutter_service_worker.js'):
            self.send_response(404)
            self.send_header('Cache-Control', 'no-store')
            self.end_headers()
            return
        super().do_GET()

    def end_headers(self):
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Access-Control-Allow-Origin', '*')
        super().end_headers()


def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8099
    if not os.path.isdir(ROOT):
        sys.exit('构建产物不存在：%s\n先执行 flutter build web' % ROOT)
    srv = ThreadingHTTPServer(('0.0.0.0', port), Handler)
    print('serving %s at http://0.0.0.0:%d/  (log: LOCAL=本机 REMOTE=局域网)' % (ROOT, port))
    sys.stdout.flush()
    srv.serve_forever()


if __name__ == '__main__':
    main()
