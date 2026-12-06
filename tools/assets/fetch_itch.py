#!/usr/bin/env python3
"""Downloads a free (pay-what-you-want, $0) file from an itch.io page, the way
the browser's "No thanks, just take me to the downloads" button does. Used for
the CC0 placeholder packs (docs/asset-pipeline.md, route A; LICENSES.md).

  python3 tools/assets/fetch_itch.py <itch page url> [file name filter] [out folder]
  python3 tools/assets/fetch_itch.py https://quaternius.itch.io/universal-base-characters Standard

Without a filter it lists the files; the filter is part of a file name or an upload id. Downloads go to ~/.cache/hibi-market-assets
by default (third-party sources stay outside the repo; only the files we use are
copied into the project).
"""
import http.cookiejar
import json
import os
import re
import sys
import urllib.parse
import urllib.request

CACHE = os.path.expanduser("~/.cache/hibi-market-assets")


def main():
    page, wanted = sys.argv[1].rstrip("/"), (sys.argv[2] if len(sys.argv) > 2 else "")
    out = sys.argv[3] if len(sys.argv) > 3 else CACHE
    jar = http.cookiejar.CookieJar()
    opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar))
    opener.addheaders = [("User-Agent", "Mozilla/5.0 (asset fetcher)")]

    def get(url, form=None):
        data = urllib.parse.urlencode(form).encode() if form is not None else None
        with opener.open(url, data, timeout=60) as response:
            return response.read().decode("utf-8", "replace")

    def csrf(html):
        return re.search(r'name="csrf_token" value="([^"]+)"', html).group(1)

    html = get(page)
    download_page = json.loads(get(page + "/download_url", {"csrf_token": csrf(html)}))["url"]
    html = get(download_page)
    files = []
    for match in re.finditer(r'data-upload_id="(\d+)"', html):
        segment = re.sub(r"<[^>]+>", " ", html[match.start():match.start() + 900])
        name = re.search(r"Download\s+(.+?\.(?:zip|rar|7z|glb|gltf|fbx|blend))", segment)
        files.append((match.group(1), name.group(1).strip() if name else "?"))
    if not wanted:
        for upload, name in files:
            print(upload, name)
        return
    for upload, name in files:
        if wanted.lower() not in name.lower() and wanted != upload:
            continue
        if name == "?":
            name = f"{page.rsplit('/', 1)[-1]}_{upload}.zip"
        target = os.path.join(out, name)
        if os.path.exists(target):
            print("already have", target)
            continue
        answer = json.loads(get(f"{page}/file/{upload}?source=game_download", {"csrf_token": csrf(html)}))
        if "url" not in answer:
            sys.exit(f"itch.io refused {name}: {answer}")
        link = answer["url"]
        os.makedirs(out, exist_ok=True)
        with opener.open(link, timeout=600) as response, open(target + ".part", "wb") as f:
            while chunk := response.read(1 << 20):
                f.write(chunk)
        os.replace(target + ".part", target)
        print("downloaded", target)


if __name__ == "__main__":
    main()
