import requests
import vdf
try:
    import util
except ImportError:
    util = None
from collections import defaultdict
from requests.structures import CaseInsensitiveDict
from typing import Any

# https://github.com/dixon2004/python-tf2-utilities/
def fetch_game_file(file: str) -> dict[Any, Any]:
    response = requests.get(f'https://raw.githubusercontent.com/SteamDatabase/GameTracking-TF2/master/{file}', timeout=15)
    if response.status_code == 200:
        raw_bytes = response.content
        if raw_bytes.startswith(b'\xff\xfe') or raw_bytes.startswith(b'\xfe\xff'):
            text = raw_bytes.decode('utf-16')
        else:
            text = raw_bytes.decode('utf-8-sig', errors='replace').replace('\x00', '')
        return vdf.loads(text.lstrip('\ufeff'))
    else:
        raise Exception(f"Failed to get {file}.")

def _extract_tokens(vdf_data: dict[Any, Any]) -> CaseInsensitiveDict:
    ci = CaseInsensitiveDict(vdf_data)
    lang_block = CaseInsensitiveDict(ci.get("lang", {}))
    return CaseInsensitiveDict(lang_block.get("Tokens", {}))

items_game = fetch_game_file("tf/scripts/items/items_game.txt")["items_game"]
strings_english = _extract_tokens(fetch_game_file("tf/resource/tf_english.txt"))
try:
    strings_korean = _extract_tokens(fetch_game_file("tf/resource/tf_korean.txt"))
except Exception as e:
    msg = f"Could not load tf_korean.txt, falling back to tf_english.txt ({e})"
    if util is not None:
        util.log(msg, "WARNING")
    else:
        print(f"[WARNING] {msg}")
    strings_korean = CaseInsensitiveDict()

STRINGS_BY_LANG: dict[str, CaseInsensitiveDict] = {
    "en": strings_english,
    "ko": strings_korean,
}

def get_tf_token(token: str, lang: str | None = None) -> str | None:
    target = lang or (util.CURRENT_LANG if util is not None else "en")
    lang_tokens = STRINGS_BY_LANG.get(target)
    if lang_tokens and token in lang_tokens and lang_tokens[token] != "":
        return lang_tokens[token]
    if token in strings_english:
        return strings_english[token]
    return None

modelmapping: dict[str,str] = {}
for key, data in items_game["items"].items():
    data=defaultdict(str,data)
    if len(data["model_player"])>0:
        modelmapping[data["item_class"]] = data["model_player"]
        modelmapping[data["item_type_name"].strip("#").lower()] = data["model_player"] # Three-Rune Sword fix because someone named it tf_weapon_bat instead of tf_weapon_sword in items_game.txt:items
    if len(data["prefab"])>0 and data["prefab"]!="valve":
        prefab_data = items_game["prefabs"][data["prefab"].split(" ")[-1]]
        if "model_player" in prefab_data:
            modelmapping[data["name"].lower()] = prefab_data["model_player"]
    if "model_player_per_class" in data:
        modelmapping[data["item_class"]] = data["model_player_per_class"][list(data["model_player_per_class"].keys())[0]]


for key, data in items_game["prefabs"].items():
    if "model_player" in data and "item_class" in data:
        modelmapping[data["item_class"]] = data["model_player"]
