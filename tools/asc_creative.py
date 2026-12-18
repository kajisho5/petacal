#!/usr/bin/env python3
"""App Store の「ヘッダー」と「検索結果」の画像を API で入れる（iOS 27 からの creative assets）。

store/creative/<言語>/header.png（3840×1646）・search.png（3840×2560）を、iPhone／iPad のバージョンの各言語に置く。
いま置いてある分は入れ替える。何回動かしても大丈夫。

Modes (first argument):
  check  read only: the target version, what is placed now, the accepted specs
  apply  upload and place

置く先のバージョン：提出の準備中のもの（PREPARE_FOR_SUBMISSION など）。配信中のバージョンには置けない
（2026-12-18 に確かめた。HTTP 409「The asset must be in the APPROVED state because the parent is already
approved.」：画像は、次のバージョンと一緒に審査を通ってから出る）。準備中のバージョンが無ければ、apply で
環境変数 VERSION（例 1.1）のバージョンを作る。

元にしたもの：kajisho5/runway の templates/appstore/asc_creative.py（playbook 6 章）。
出典：https://developer.apple.com/documentation/appstoreconnectapi/app-asset-library
Env: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8_BASE64, BUNDLE_ID.
"""
import sys
import time
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import asc_products as asc  # noqa: E402  (the same key handling and HTTP helper)

ROOT = Path(__file__).resolve().parent.parent / "store" / "creative"
KINDS = {"header.png": "PRODUCT_PAGE_HEADER_ASSET", "search.png": "APP_STORE_SEARCH_RESULTS_ASSET"}
EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}
MODE = sys.argv[1] if len(sys.argv) > 1 else "check"


def must(res, what):
    status, body = res
    if status >= 300:
        sys.exit(f"::error::できなかった：{what}（HTTP {status}）")
    return body


def target_version(app_id):
    versions = must(asc.call("GET", f"/v1/apps/{app_id}/appStoreVersions",
                             query={"filter[platform]": "IOS", "limit": 10}), "バージョンを読む")["data"]
    for v in versions:
        print(f"  バージョン {v['attributes']['versionString']}：{v['attributes']['appStoreState']}")
    ver = next((v for v in versions if v["attributes"]["appStoreState"] in EDITABLE), None)
    if not ver:
        want = asc.os.environ.get("VERSION", "").strip()
        if MODE != "apply" or not want:
            print(f"■ 置く先：提出の準備中のバージョンが無い（apply で VERSION のバージョンを作る：{want or '未指定'}）")
            sys.exit(0)
        print(f"■ 提出の準備中のバージョンが無いので、{want} を作る（審査には出さない）")
        ver = must(asc.call("POST", "/v1/appStoreVersions", {"data": {
            "type": "appStoreVersions", "attributes": {"platform": "IOS", "versionString": want},
            "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}}), f"バージョン {want} を作る")["data"]
    print(f"■ 置く先：{ver['attributes']['versionString']}（{ver['attributes']['appStoreState']}）")
    return ver


def groups_for(ref, ptype, spec):
    """この置き場所（ptype）で、この画像の仕様（spec）を受け付ける枠の名前（placementGroup）。"""
    entry = next((e for e in ref.get("placementTypes", []) if e.get("placementTypeId") == ptype), None)
    if not entry:
        sys.exit(f"::error::Apple の一覧に {ptype} がない（このアプリではまだ使えない）")
    out = [m["placementGroupId"] for m in entry.get("specMappings", []) if spec in m.get("specs", [])]
    if not out:
        sys.exit(f"::error::{ptype}：仕様 {spec} を受け付ける枠がない（{entry.get('specMappings')}）")
    return out[0]


def upload(lib, f, lang):
    data = f.read_bytes()
    img = must(asc.call("POST", "/v1/appAssetLibraryImages", {"data": {
        "type": "appAssetLibraryImages",
        "attributes": {"fileName": f"{lang}-{f.name}", "fileSize": len(data), "category": "CREATIVE_ASSETS",
                       "referenceName": f"creative {f.stem} {lang}"},
        "relationships": {"assetLibrary": {"data": {"type": "appAssetLibraries", "id": lib}}}}}),
        f"{lang} {f.name} の場所を取る")["data"]
    for op in img["attributes"]["uploadOperations"]:
        req = urllib.request.Request(op["url"], method=op["method"],
                                     data=data[op["offset"]:op["offset"] + op["length"]],
                                     headers={h["name"]: h["value"] for h in op["requestHeaders"]})
        with urllib.request.urlopen(req, timeout=180):
            pass
    must(asc.call("PATCH", f"/v1/appAssetLibraryImages/{img['id']}", {"data": {
        "type": "appAssetLibraryImages", "id": img["id"], "attributes": {"uploaded": True}}}), f"{lang} {f.name} を確定する")
    for _ in range(40):
        a = must(asc.call("GET", f"/v1/appAssetLibraryImages/{img['id']}"), "画像の状態を読む")["data"]["attributes"]
        if a["state"] == "PREPARE_FOR_SUBMISSION":
            return img["id"], a["specId"]
        if a["state"] == "FAILED":
            sys.exit(f"::error::{lang} {f.name}：Apple の処理で失敗（{a.get('stateDetails')}）")
        time.sleep(6)
    sys.exit(f"::error::{lang} {f.name}：4 分待っても処理が終わらない（状態 {a['state']}）")


def main():
    app_id = must(asc.call("GET", "/v1/apps", query={"filter[bundleId]": asc.os.environ["BUNDLE_ID"].strip()}),
                  "アプリを読む")["data"][0]["id"]
    ver = target_version(app_id)
    lib = must(asc.call("GET", f"/v1/apps/{app_id}/assetLibrary"), "アセットライブラリを読む")["data"]["id"]
    ref = must(asc.call("GET", "/v1/appAssetLibraryRefData", query={
        "fields[appAssetLibraryRefData]": "placementTypes", "filter[placementTypes]": ",".join(KINDS.values())}),
        "Apple の一覧を読む")["data"]
    ref = (ref[0] if isinstance(ref, list) else ref)["attributes"]
    for e in ref.get("placementTypes", []):
        if e.get("placementTypeId") in KINDS.values():
            print(f"  {e['placementTypeId']}：枠 {[(m.get('placementGroupId'), m.get('specs')) for m in e.get('specMappings', [])]}")
    if MODE == "apply":
        # 前の実行が途中で止まって、上げかけのまま残った画像を片づける
        for o in must(asc.call("GET", f"/v1/appAssetLibraries/{lib}/images",
                               query={"filter[state]": "AWAITING_UPLOAD", "limit": 50}), "上げかけの画像を読む")["data"]:
            if (o["attributes"].get("referenceName") or "").startswith("creative "):
                must(asc.call("DELETE", f"/v1/appAssetLibraryImages/{o['id']}"), "上げかけの画像を消す")
                print(f"  上げかけの {o['attributes']['referenceName']} を消した")
    locs = must(asc.call("GET", f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations"), "言語を読む")["data"]
    for loc in locs:
        lang = loc["attributes"]["locale"]
        for name, ptype in KINDS.items():
            f = ROOT / lang / name
            old = must(asc.call("GET", f"/v1/appStoreVersionLocalizations/{loc['id']}/placements",
                                query={"filter[placementType]": ptype}), "いまの置き場所を読む")["data"]
            print(f"  {lang} {ptype}：いま {len(old)} 件 {[o['attributes'].get('state') for o in old]}"
                  + ("" if f.is_file() else f"（{f.relative_to(ROOT.parent.parent)} が無いので飛ばす）"))
            if MODE != "apply" or not f.is_file():
                continue
            # 先にいまの分を外す（画像の名前は重ねられないので、上げる前に消す）
            for o in old:
                must(asc.call("DELETE", f"/v1/appAssetLibraryPlacements/{o['id']}"), "いまの置き場所を外す")
            for o in must(asc.call("GET", f"/v1/appAssetLibraries/{lib}/images",
                                   query={"filter[referenceName]": f"creative {f.stem} {lang}", "limit": 50}),
                          "前の画像を読む")["data"]:
                must(asc.call("DELETE", f"/v1/appAssetLibraryImages/{o['id']}"), "前の画像を消す")
                print(f"  {lang}：前の {name} を消した")
            image, spec = upload(lib, f, lang)
            group = groups_for(ref, ptype, spec)
            p = must(asc.call("POST", "/v1/appAssetLibraryPlacements", {"data": {
                "type": "appAssetLibraryPlacements",
                "attributes": {"placementType": ptype, "placementGroup": group},
                "relationships": {"image": {"data": {"type": "appAssetLibraryImages", "id": image}},
                                  "appStoreVersionLocalization": {"data": {"type": "appStoreVersionLocalizations",
                                                                           "id": loc["id"]}}}}}),
                f"{lang} {name} を置く")["data"]
            print(f"  {lang}：{name} を入れた（枠 {group}・状態 {p['attributes'].get('state')}）")
    if asc.problems:
        sys.exit("::error::" + " / ".join(asc.problems))
    print("おわり")


main()
