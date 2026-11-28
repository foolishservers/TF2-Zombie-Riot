import util
import json
from unicodedata import name as unicode_name
from typing import Any

FILEDATA = util.read("./TF2-Zombie-Riot/addons/sourcemod/scripting/shared/status_effects.sp")

def build():
    out = util.out_dir()
    effectdata = FILEDATA.split("strcopy(data.BuffName, sizeof(data.BuffName),")
    effectdata = [item.split("StatusEffect_AddGlobal(data);")[0] for i,item in enumerate(effectdata) if i > 0]
    effectdata_parsed: list[dict[str,Any]] = []
    for status_effect in effectdata:
        raw_name = status_effect[2:].split('");')[0]
        en_name = util.get_key(raw_name, silent=True, empty_on_fail=True, lang="en")
        localized_name = util.get_key(raw_name, silent=True, empty_on_fail=True)
        icon = status_effect.split('sizeof(data.HudDisplay), "')[1].split('");')[0]
        if icon == " ":
            icon = ""
        data = {
            "name": localized_name,
            "raw_name": en_name,
            "description": util.get_key(f"{raw_name} Desc", silent=bool(localized_name)),
            "icon": icon,
            "icon_name": " ".join([unicode_name(ch) for ch in icon]),
            "type": json.loads(status_effect.split("data.Positive")[1].split(";")[0].strip()[2:]), # true: Buff, false: Debuff
            "id": util.id_from_str(f"{raw_name}{icon}")
        }
        if data["name"] and data["icon"]:
            effectdata_parsed.append(data)

    util.write(f"{out}/data/status_effects.json", json.dumps(effectdata_parsed,indent=2))
