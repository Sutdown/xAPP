"""按坐标点击并截图，用来检查各个页面。

    python tools/probe.py 输出目录
"""

import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from shot import Cdp, start_chrome, ws_url  # noqa: E402

URL = 'http://127.0.0.1:8099/'

# (x, y) 是 430x932 视口下的 CSS 坐标
STEPS = [
    ('1-todo', (72, 890)),
    ('2-skills', (358, 890)),
    ('3-drawer', (44, 26)),
]


def tap(cdp, x, y):
    for t in ('mousePressed', 'mouseReleased'):
        cdp.send(
            'Input.dispatchMouseEvent',
            type=t, x=x, y=y, button='left', clickCount=1,
        )
        time.sleep(0.06)


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.getcwd(), 'shots')
    os.makedirs(out, exist_ok=True)
    port = 9334
    proc = start_chrome(port, os.path.join(os.path.expandvars('%TEMP%'), 'chrome_trace_probe'))
    try:
        cdp = Cdp(ws_url(port))
        cdp.send('Page.enable')
        cdp.send('Emulation.setDeviceMetricsOverride', width=430, height=932, deviceScaleFactor=2, mobile=True)
        cdp.send('Page.navigate', url=URL)
        time.sleep(6)

        for name, (x, y) in STEPS:
            tap(cdp, x, y)
            time.sleep(1.6)
            path = os.path.join(out, name + '.png')
            cdp.shot(path)
            print(path)
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except Exception:
            proc.kill()


if __name__ == '__main__':
    main()
