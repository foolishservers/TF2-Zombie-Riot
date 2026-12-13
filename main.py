import os
from time import time
from importlib import import_module
from types import ModuleType
import util

# any module that uses util.py requires static module (morecolors support)
MODULES: dict[str, dict[str, str | list[str]]] = {
    "static": {"file": "modules.static"},
    "phrase": {"file": "modules.phrase"},
    "encounters": {
        "file": "modules.encounters",
        "dependencies": [
            "static",
            "phrase"
        ],
        "lang_paths": ["data"]
    },
    "wavesets": {
        "file": "modules.wavesets",
        "dependencies": ["static", "phrase", "encounters"],
        "shared_paths": ["gh-pages/repo_img"],
        "lang_paths": ["wavesets", "data"]
    },
    "npcs": {
        "file": "modules.npcs",
        "dependencies": [
            "static",
            "phrase",
            "wavesets" # npcs_by_category.json
        ]
    },
    "music": {
        "file": "modules.music",
        "dependencies": [
            "static",
            "wavesets" # music_by_title.json
        ],
        "lang_paths": ["data"]
    },
    "items": {
        "file": "modules.weapon",
        "dependencies": [
            "static",
            "phrase",
            "wavesets" # complete_item_map.json
        ],
        "shared_paths": ["gh-pages/icons"],
        "lang_paths": ["data"]
    },
    "embeds": {
        "file": "modules.embeds",
        "dependencies": ["items"],
        "lang_paths": ["embed"]
    },
    "skilltree": {
        "file": "modules.skilltree",
        "dependencies": [
            "static",
            "phrase"
        ],
        "lang_paths": ["data"]
    },
    "statusfx": {
        "file": "modules.status_effects",
        "dependencies": [
            "static",
            "phrase"
        ],
        "lang_paths": ["data"]
    }
}

REQUESTED_SCOPE = [x.lower() for x in os.environ["SCOPE"].split(",") if (x.lower() in MODULES.keys())] if "SCOPE" in os.environ else list(MODULES.keys())
print("SCOPE", REQUESTED_SCOPE)

RESOLVED_ORDER: list[str] = []
LOADED_MODULES: dict[str, ModuleType] = {}

def resolve_module(module_name: str):
    if module_name in RESOLVED_ORDER:
        return
    module_data = MODULES[module_name]
    if "dependencies" in module_data:
        for dep in module_data["dependencies"]:
            if dep not in RESOLVED_ORDER:
                if dep not in REQUESTED_SCOPE:
                    print(f"[{module_name}] Resolving dependency {dep}")
                resolve_module(dep)
    RESOLVED_ORDER.append(module_name)

for item in REQUESTED_SCOPE:
    resolve_module(item)

# 1. Load modules & create shared asset directories once
for module_name in RESOLVED_ORDER:
    module_data = MODULES[module_name]
    for shared_dir in module_data.get("shared_paths", []):
        os.makedirs(shared_dir, exist_ok=True)
    print(f"[{module_name}] Loading module ({module_data['file']})")
    start = time()
    LOADED_MODULES[module_name] = import_module(str(module_data["file"]))
    print(f"[{module_name}] Initialized in {time()-start:.2f}s")

# 2. Build language-specific pages & data for each configured language
for lang in util.LANGUAGES:
    util.set_lang(lang)
    out_root = util.out_dir(lang)
    os.makedirs(out_root, exist_ok=True)
    print(f"\n==================== Building language: {lang} ({out_root}) ====================")
    for module_name in RESOLVED_ORDER:
        module_data = MODULES[module_name]
        for rel_dir in module_data.get("lang_paths", []):
            os.makedirs(f"{out_root}/{rel_dir}", exist_ok=True)
        mod = LOADED_MODULES[module_name]
        if hasattr(mod, "build"):
            print(f"[{module_name}:{lang}] ========================================")
            start = time()
            mod.build()
            print(f"[{module_name}:{lang}] Took {time()-start:.2f}s")
