"""Orders Swift files so that every core gets about the same amount of source, and writes the map of their object files.
usage: order-files.py <cores> <folder for object files> <files...>    Prints the files, one on each line."""
import json, os, sys
cores, folder, files = int(sys.argv[1]), sys.argv[2], sorted(sys.argv[3:], key=os.path.getsize, reverse=True)
groups = [[] for _ in range(cores)]; sizes = [0] * cores; most = -(-len(files) // cores)
for f in files:
    i = min((i for i in range(cores) if len(groups[i]) < most), key=lambda i: sizes[i])
    groups[i].append(f); sizes[i] += os.path.getsize(f)
objects = {f: {"object": f"{folder}/{os.path.basename(f)[:-6]}.o"} for f in files}
with open(f"{folder}/map.json", "w") as out: json.dump({"": {}, **objects}, out)
print(*(f for g in groups for f in g), sep="\n")
