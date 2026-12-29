# usage: assets.py <compiled assets> <app sources> <output folder>
# Adds the image sets of an app's Assets.xcassets to the tests' own, and copies products.json.
import json, pathlib, shutil, sys

own, app, out = map(pathlib.Path, sys.argv[1:])
target = out / "Assets.simassets"
shutil.rmtree(target, ignore_errors=True)
shutil.copytree(own, target)
index = json.loads((target / "index.json").read_text())
for folder in sorted((app / "Assets.xcassets").glob("*.imageset")):
    renditions = []
    for image in json.loads((folder / "Contents.json").read_text())["images"]:
        shutil.copy(folder / image["filename"], target / "files")
        renditions.append({"file": "files/" + image["filename"], "scale": int(image["scale"][0]), "traits": {}})
    index["images"][folder.stem] = {"renditions": renditions}
(target / "index.json").write_text(json.dumps(index))
shutil.copy(app / "products.json", out)
