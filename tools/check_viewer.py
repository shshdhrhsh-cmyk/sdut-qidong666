"""Offline browser regression with Playwright. No external server required."""
from pathlib import Path
from urllib.parse import quote
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from threading import Thread
from functools import partial
import argparse
from playwright.sync_api import sync_playwright

from prepare import ROOT


def check(browser, url, out):
    page = browser.new_page(viewport=dict(width=1200, height=760))
    page.set_default_timeout(90000)
    errors, requests = [], []
    page.on('pageerror',lambda error:errors.append(str(error)))
    page.on('console',lambda msg:errors.append(msg.text) if msg.type=='error' else None)
    page.on('request',lambda req:requests.append(req.url[:240])
            if not req.url.startswith(('data:', 'blob:')) else None)
    page.goto(url)
    page.wait_for_selector('button.active')
    page.context.set_offline(True)
    buttons = page.locator('nav button')
    assert buttons.count()==16
    out.mkdir(exist_ok=True, parents=True)

    def capture(i, prefix=''):
        button = buttons.nth(i)
        button.click()
        page.wait_for_function('!pending')
        assert button.get_attribute('aria-pressed')=='true'
        assert page.evaluate('r.info.render.triangles')>0
        page.screenshot(path=out/f'{prefix}{i}.png')
        print(prefix, i, button.inner_text(), flush=True)

    for i in range(buttons.count()):
        capture(i)
    start = page.evaluate('cam.position.toArray()')
    page.mouse.move(680,320)
    page.mouse.down()
    page.mouse.move(714,283)
    page.mouse.up()
    assert page.evaluate('cam.position.toArray()')!=start
    zoom = page.evaluate('controls.getDistance()')
    page.mouse.wheel(0,-120)
    page.wait_for_function('d=>controls.getDistance()<d',arg=zoom)
    target = page.evaluate('controls.target.toArray()')
    page.mouse.down(button='right')
    page.mouse.move(675,335)
    page.mouse.up(button='right')
    assert page.evaluate('controls.target.toArray()')!=target
    print('Rotation, zoom, and pan passed',flush=True)
    page.set_viewport_size(dict(width=390,height=844))
    for i in [0,1,5,6,10,14]:
        capture(i,'mobile')
    assert len(requests)==1, requests
    assert not errors, errors
    print('No errors or additional network requests')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--folder',type=Path,default=ROOT/'build')
    parser.add_argument('--out',type=Path,default=ROOT/'build/browser')
    parser.add_argument('--chromium',help='Optional system Chromium executable')
    args = parser.parse_args()
    page = args.folder/'双击预览校园.html'
    if not page.is_file():
        parser.error('Missing '+str(page))
    handler = partial(SimpleHTTPRequestHandler,directory=str(args.folder))
    with ThreadingHTTPServer(('127.0.0.1',0),handler) as server, sync_playwright() as p:
        thread = Thread(target=server.serve_forever,daemon=True)
        thread.start()
        browser = p.chromium.launch(executable_path=args.chromium)
        try:
            check(browser,f'http://127.0.0.1:{server.server_port}/'+quote(page.name),args.out)
        finally:
            browser.close()
            server.shutdown()


if __name__=='__main__':
    main()
