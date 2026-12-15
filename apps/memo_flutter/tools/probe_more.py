"""检查记录页、我的信息、设置、足迹按年视图。

    python tools/probe_more.py 输出目录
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
    port = 9336
    proc = start_chrome(port, os.path.join(os.path.expandvars('%TEMP%'), 'chrome_trace_more'))
    try:
        cdp = Cdp(ws_url(port))
        cdp.send('Page.enable')
        cdp.send('Emulation.setDeviceMetricsOverride', width=430, height=932, deviceScaleFactor=2, mobile=True)
        cdp.send('Page.navigate', url=URL)
        time.sleep(6)

        def shot(name, wait=1.5):
            time.sleep(wait)
            path = os.path.join(out, name + '.png')
            cdp.shot(path)
            print(path)

        # 记录页默认状态（等字体渲染完成，否则首帧中文会缺字）
        shot('0-journal', 3.0)

        # 抽屉 → 我的信息
        tap(cdp, 44, 26)
        time.sleep(1.2)
        tap(cdp, 100, 383)
        shot('1-me')

        # 返回 → 抽屉 → 设置
        tap(cdp, 28, 28)
        time.sleep(1.0)
        tap(cdp, 44, 26)
        time.sleep(1.2)
        tap(cdp, 100, 428)
        shot('2-settings')

        # 返回 → 抽屉 → 足迹统计 → 按年
        tap(cdp, 28, 28)
        time.sleep(1.0)
        tap(cdp, 44, 26)
        time.sleep(1.2)
        tap(cdp, 170, 222)
        time.sleep(1.6)
        shot('3-month', 0.3)
        tap(cdp, 236, 151)
        shot('4-year')
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except Exception:
            proc.kill()


if __name__ == '__main__':
    main()
