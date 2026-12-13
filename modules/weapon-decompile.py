# Parse all items, weapons and their paps.
import vdf
import os
import subprocess
import json
from gamedata import modelmapping, indexmapping
from typing import Any
from dotenv import load_dotenv

type WeaponData = dict[str,str]

def read(filename:str) -> str:
    # Windows-specific fix to: https://stackoverflow.com/questions/9233027/unicodedecodeerror-charmap-codec-cant-decode-byte-x-in-position-y-character
    # No idea if applying encoding="utf-8" everywhere changes anything, better be safe
    if os.name == 'nt':
        with open(filename, 'r', encoding="utf-8") as f:
            return f.read()
    else:
        with open(filename, 'r') as f:
            return f.read()

def write(filename:str, val:str):
    with open(filename, 'w+') as f:
        f.write(str(val))
    return True

CFG_WEAPONS: dict[str,Any] = vdf.loads(read("./TF2-Zombie-Riot/addons/sourcemod/configs/zombie_riot/weapons.cfg"))["Weapons"]
load_dotenv()

def load_model_blacklist(filename: str = "./config/model_blacklist.yml") -> list[str]:
    if not os.path.isfile(filename):
        return []
    entries: list[str] = []
    for raw_line in read(filename).splitlines():
        line = raw_line.split("#", 1)[0].strip()
        if line.startswith("-"):
            entry = line[1:].strip().strip("\"'")
            if entry:
                entries.append(entry.replace("\\", "/"))
    return entries

MODEL_BLACKLIST: list[str] = load_model_blacklist()

def is_blacklisted(path: str) -> bool:
    normalized = path.replace("\\", "/")
    return any(
        normalized == entry or normalized.startswith(entry.rstrip("/") + "/")
        for entry in MODEL_BLACKLIST
    )

DECOMPILED_MDLS: set[str] = set()
DECOMPILED_OUTPUTS: set[tuple[str, str]] = set()
def decompile_model(path:str):
    if path in DECOMPILED_MDLS:
        return
    DECOMPILED_MDLS.add(path)

    if is_blacklisted(path):
        print(f"[Decompile] Skipping blacklisted model: {path}")
        return

    pure_filename = path.split("/")[-1].split(".")[0]
    prefix = ""
    if os.path.isfile(f"TF2-Zombie-Riot/{path}"):
        mdl_path = f"TF2-Zombie-Riot/{path}"
    elif os.path.isdir("models") and os.path.isfile(f"models/{path}"): # NOTE: https://tf2content.loadout.tf/
        mdl_path = f"models/{path}"
        prefix = "tf_"
    else:
        return

    output_key = (prefix, pure_filename)
    if output_key in DECOMPILED_OUTPUTS:
        return
    DECOMPILED_OUTPUTS.add(output_key)

    os.environ["WINEDEBUG"] = "-all" # Cleaner logs when decompiling on linux
    print(f"Attempting decompile: {mdl_path}")
    subprocess.run(["./CrowbarDecompiler(1.1).exe",mdl_path,f"{prefix}decompiled/"])

    # Generate bodygroup mappings for model
    qc_path = f"{prefix}decompiled/{pure_filename}.qc"
    if not os.path.isfile(qc_path):
        print(f"[WARN] Decompile produced no QC file for {mdl_path} (expected {qc_path})")
        return
    qcdata = read(qc_path)
    bodygroup_idx = 1
    bodygroup_map = {}
    for line in qcdata.splitlines():
        if line.strip().startswith("studio"):
            bodygroup_map[2**(bodygroup_idx-1)]=line.split(" ")[-1].strip('"')
            bodygroup_idx += 1
    write(f"{prefix}decompiled/{pure_filename}.json", json.dumps(bodygroup_map,indent=2))

class Weapon:
    def __init__(self, weapon_name: str, weapon_data: WeaponData):
        if weapon_name == "Wrench":
            decompile_model("models/weapons/c_models/c_wrench/c_wrench.mdl")
        elif "model_weapon_override" in weapon_data:
            decompile_model(weapon_data["model_weapon_override"])
        elif "index" in weapon_data and weapon_data["index"] in indexmapping:
            decompile_model(indexmapping[weapon_data["index"]])
        elif "classname" in weapon_data and weapon_data["classname"] in modelmapping:
            decompile_model(modelmapping[weapon_data["classname"]])

        # Flat traversal since structure isn't needed in the decompilation process
        pap_idx = 1
        while pap_idx > 0:
            pap_key = f"pap_{pap_idx}_"
            if f"{pap_key}desc" not in weapon_data:
                if f"{pap_key}model_weapon_override" in weapon_data:
                    if weapon_data[f"{pap_key}model_weapon_override"] != "models/empty.mdl":
                        raise Exception(f"Weapon has model override but no description! {weapon_name} -> {pap_key}")
                pap_idx = -1
            else:
                if f"{pap_key}model_weapon_override" in weapon_data:
                    decompile_model(weapon_data[f"{pap_key}model_weapon_override"])
                elif f"{pap_key}index" in weapon_data and weapon_data[f"{pap_key}index"] in indexmapping:
                    decompile_model(indexmapping[weapon_data[f"{pap_key}index"]])
                elif f"{pap_key}classname" in weapon_data and weapon_data[f"{pap_key}classname"] in modelmapping:
                    decompile_model(modelmapping[weapon_data[f"{pap_key}classname"]])
                pap_idx += 1

class GenericItem:
    def __init__(self, item_data: dict[str,Any]):
        self.is_item_category:bool="enhanceweapon_click" not in item_data and "cost" not in item_data
        self.is_weapon:bool=(("desc" in item_data) or ("author" in item_data)) and "weaponkit" not in item_data
        self.is_weapon_kit:bool="weaponkit" in item_data
        self.is_category:bool="author" not in item_data and "filter" in item_data and "whiteout" not in item_data

print("Parsing Weapon List...")

def item_block(data:dict[str,Any]):
    if "hidden" not in data:
        for item in data:
            item_data = data[item]
            itm = GenericItem(item_data)
            if itm.is_weapon:
                Weapon(item,item_data)
            elif itm.is_weapon_kit:
                Weapon(item,item_data)
                for k,v in item_data.items():
                    if GenericItem(v).is_weapon:
                        Weapon(k,v)
            elif item[0].isupper() and itm.is_category: # unneeded data is always lowercase...
                item_block(item_data)

for item_category in CFG_WEAPONS:
    if GenericItem(CFG_WEAPONS[item_category]).is_item_category:
        item_block(CFG_WEAPONS[item_category])
