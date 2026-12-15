"""检查侧栏改版与统计页：侧栏 → 近半年格子 → 统计页（按月 / 看某天 / 按年）。

    python tools/probe_stats.py 输出目录
"""

import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from shot import Cdp, start_chrome, ws_url  # noqa: E402

URL = 'http://127.0.0.1:8099/'

# 430x932 视口下的 CSS 坐标
STEPS = [
    ('1-drawer', [(44, 26)]),
    ('2-stats-month', [(160, 300)]),
    ('3-stats-day', [(93, 258)]),
    ('4-stats-year', [(236, 151)]),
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
    port = 9335
    proc = start_chrome(port, os.path.join(os.path.expandvars('%TEMP%'), 'chrome_trace_stats'))
    try:
        cdp = Cdp(ws_url(port))
        cdp.send('Page.enable')
        cdp.send('Emulation.setDeviceMetricsOverride', width=430, height=932, deviceScaleFactor=2, mobile=True)
        cdp.send('Page.navigate', url=URL)
        time.sleep(6)

        for name, taps in STEPS:
            for x, y in taps:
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
