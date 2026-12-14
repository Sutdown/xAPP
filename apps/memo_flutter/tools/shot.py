"""用 Chrome DevTools Protocol 给 Flutter web 页面截图。

    python tools/shot.py [url] [输出目录]

Flutter web 首帧要等 CanvasKit 加载 + 字体就绪，所以固定等一段时间再截，
并且用 Emulation.setDeviceMetricsOverride 把视口锁成 iPhone 尺寸 @2x。
"""

import base64
import json
import os
import subprocess
import sys
import tempfile
import time
import urllib.request

import websocket

CHROME = r'C:\Program Files\Google\Chrome\Application\chrome.exe'


def start_chrome(port, profile):
    return subprocess.Popen(
        [
            CHROME,
            '--headless=new',
            '--disable-gpu',
            '--hide-scrollbars',
            '--no-first-run',
            '--no-default-browser-check',
            '--remote-debugging-port=%d' % port,
            '--user-data-dir=%s' % profile,
            'about:blank',
        ],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


def ws_url(port, tries=40):
    for _ in range(tries):
        try:
            raw = urllib.request.urlopen('http://127.0.0.1:%d/json/list' % port, timeout=3).read()
            for t in json.loads(raw):
                if t.get('type') == 'page':
                    return t['webSocketDebuggerUrl']
        except Exception:
            time.sleep(0.3)
    raise RuntimeError('连不上 Chrome 调试端口')


class Cdp:
    def __init__(self, url):
        self.ws = websocket.create_connection(url, timeout=60)
        self.i = 0

    def send(self, method, **params):
        self.i += 1
        self.ws.send(json.dumps({'id': self.i, 'method': method, 'params': params}))
        while True:
            msg = json.loads(self.ws.recv())
            if msg.get('id') == self.i:
                if 'error' in msg:
                    raise RuntimeError(msg['error'])
                return msg.get('result', {})

    def shot(self, path):
        r = self.send('Page.captureScreenshot', format='png', captureBeyondViewport=False)
        with open(path, 'wb') as f:
            f.write(base64.b64decode(r['data']))


def main():
    url = sys.argv[1] if len(sys.argv) > 1 else 'http://127.0.0.1:8099/'
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(tempfile.gettempdir(), 'trace_shot')
    os.makedirs(out, exist_ok=True)

    port = 9333
    profile = os.path.join(tempfile.gettempdir(), 'chrome_trace_shot')
    proc = start_chrome(port, profile)
    try:
        cdp = Cdp(ws_url(port))
        cdp.send('Page.enable')
        cdp.send('Runtime.enable')
        cdp.send(
            'Emulation.setDeviceMetricsOverride',
            width=430, height=932, deviceScaleFactor=2, mobile=True,
        )
        cdp.send('Page.navigate', url=url)
        time.sleep(6)

        # 抓一遍控制台报错，红屏 / 布局异常都会在这里冒出来
        errs = cdp.send('Runtime.evaluate', expression='window.__errs || ""', returnByValue=True)
        _ = errs.get('result', {}).get('value')

        cdp.shot(os.path.join(out, 'screen.png'))
        print(os.path.join(out, 'screen.png'))
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except Exception:
            proc.kill()


if __name__ == '__main__':
    main()
