"""检查新版记录页（展开入口）、侧栏四个月与整页写作页。

    python tools/probe_compose.py 输出目录
"""

import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from shot import Cdp, start_chrome, ws_url  # noqa: E402

URL = 'http://127.0.0.1:8099/'


def tap(cdp, x, y):
    for t in ('mousePressed', 'mouseReleased'):
        cdp.send('Input.dispatchMouseEvent', type=t, x=x, y=y, button='left', clickCount=1)
        time.sleep(0.06)


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.getcwd(), 'shots')
    os.makedirs(out, exist_ok=True)
    port = 9337
    proc = start_chrome(port, os.path.join(os.path.expandvars('%TEMP%'), 'chrome_trace_compose'))
    try:
        cdp = Cdp(ws_url(port))
        cdp.send('Page.enable')
        cdp.send('Page.navigate', url=URL)
        time.sleep(7)
        # 视口覆盖放在导航之后再设：先设再导航会让 Flutter web 画布空掉
        cdp.send('Emulation.setDeviceMetricsOverride', width=430, height=932, deviceScaleFactor=2, mobile=True)
        time.sleep(2.5)

        def shot(name, wait=1.5):
            time.sleep(wait)
            path = os.path.join(out, name + '.png')
            cdp.shot(path)
            print(path)

        shot('0-journal', 1.0)

        # 点药丸里的展开图标（发送键左侧）
        tap(cdp, 347, 285)
        shot('1-compose')

        # 返回记录页
        tap(cdp, 26, 26)
        time.sleep(1.2)

        # 打开侧栏
        tap(cdp, 44, 26)
        shot('2-drawer')
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except Exception:
            proc.kill()


if __name__ == '__main__':
    main()
