# Parse all items, weapons and their paps.
import util
import vdf
import os
import json
from modules.gamedata import items_game, modelmapping, indexmapping, get_tf_token
from collections import defaultdict
from re import sub
from typing import Any
type WeaponAttributes = dict[str,list[str]]
type WeaponData = dict[str,str]
type SubweaponList = dict[str,str | list[Weapon | WeaponPap]]

# THUMBNAIL ========================================================================
# Patch pyassimp to prevent null pointer error
# NOTE workflow uses 'venv' instead of '.venv'; Windows uses 'Lib/site-packages'
for _pyassimp_dir in (
    "venv/lib/python3.14/site-packages/pyassimp",
    ".venv/lib/python3.14/site-packages/pyassimp",
    "venv/Lib/site-packages/pyassimp",
    ".venv/Lib/site-packages/pyassimp",
):
    if os.path.isdir(_pyassimp_dir):
        _core_py = f"{_pyassimp_dir}/core.py"
        util.write(_core_py, util.read(_core_py).replace("""else:
                        setattr(target, name, [obj[i] for i in range(length)])""","""elif obj:
                        setattr(target, name, [obj[i] for i in range(length)])"""))

try:
    import pyassimp # noqa: E402
    from pyassimp.errors import AssimpError
except (KeyboardInterrupt, SystemExit):
    raise
except BaseException as _assimp_err:
    pyassimp = None # type: ignore[assignment]
    AssimpError = BaseException # type: ignore[assignment,misc]
    util.log(f"[Weapon] pyassimp unavailable ({_assimp_err}); pre-generated icons will still be used.", "WARNING")

try:
    import f3d
    # https://github.com/f3d-app/f3d/blob/master/examples/libf3d/python/offscreen-thumbnail/offscreen_thumbnail.py
    f3d.Engine.autoload_plugins()
    f3d.Log.set_verbose_level(f3d.Log.QUIET)
    eng = f3d.Engine.create(True)
    eng.window.size = 128,128
    opt = eng.options

    # No UI overlays in thumbnails
    opt["ui.axis"] = False
    opt["ui.fps"] = False
    opt["ui.filename"] = False
    opt["ui.metadata"] = False
    opt["ui.console"] = False
    opt["ui.cheatsheet"] = False
    opt["render.grid.enable"] = False

    # Slightly stronger lighting so assets read well at small sizes
    opt["render.light.intensity"] = 1.2
    opt["model.color.rgb"] = (.8,.8,.8)

    # Post-processing: AA + AO for better thumbnails
    opt["render.effect.antialiasing.mode"] = "fxaa"
    opt["render.effect.ambient_occlusion"] = True
except Exception as _f3d_err:
    eng = None # type: ignore[assignment]
    util.log(f"[Weapon] f3d unavailable ({_f3d_err}); pre-generated icons will still be used.", "WARNING")

def _convert_smd_to_obj(smd_path: str, obj_path: str) -> bool:
    if pyassimp is not None:
        try:
            with pyassimp.load(smd_path) as assimp_scene:
                pyassimp.export(assimp_scene, obj_path, "obj")
            return True
        except AssimpError as e:
            print(f"[WARN] pyassimp failed to load SMD '{smd_path}' (exists={os.path.exists(smd_path)}) -> {e}")
            return False

    if not os.path.isfile(smd_path):
        return False

    vertices: list[tuple[str, str, str]] = []
    normals: list[tuple[str, str, str]] = []
    faces: list[tuple[int, int, int]] = []
    in_triangles = False
    tri_verts: list[int] = []

    with open(smd_path, "r", encoding="utf-8", errors="replace") as f:
        for raw_line in f:
            line = raw_line.strip()
            if not line:
                continue
            if line == "triangles":
                in_triangles = True
                tri_verts.clear()
                continue
            if not in_triangles:
                continue
            if line == "end":
                break
            parts = line.split()
            if len(parts) >= 7:
                try:
                    float(parts[1]); float(parts[2]); float(parts[3])
                    float(parts[4]); float(parts[5]); float(parts[6])
                except ValueError:
                    tri_verts.clear()
                    continue
                idx = len(vertices) + 1
                vertices.append((parts[1], parts[2], parts[3]))
                normals.append((parts[4], parts[5], parts[6]))
                tri_verts.append(idx)
                if len(tri_verts) == 3:
                    faces.append((tri_verts[0], tri_verts[1], tri_verts[2]))
                    tri_verts.clear()
            else:
                # Material line starts a new triangle
                tri_verts.clear()

    if not faces:
        return False

    with open(obj_path, "w", encoding="utf-8") as out:
        for vx, vy, vz in vertices:
            out.write(f"v {vx} {vy} {vz}\n")
        for nx, ny, nz in normals:
            out.write(f"vn {nx} {ny} {nz}\n")
        for a, b, c in faces:
            out.write(f"f {a}//{a} {b}//{b} {c}//{c}\n")
    return True

BODYGROUP_MAPPINGS={} # file cache to prevent multiple reads
def generate_weapon_icon(weapon_data: WeaponData, weapon_name:str, pure_filename:str, prefix:str="", bodygroup_prefix:str="")->str:
    util.debug(f"[weaponicon] {weapon_name}, {pure_filename}, {prefix if prefix else "noprefix"}","weaponicon","OKBLUE")

    # Get bodygroup & check pre-generated icons first
    mdl_bodygroup = "1" if (key_bodygroup:=f"{bodygroup_prefix}weapon_bodygroup") not in weapon_data else weapon_data[key_bodygroup]
    rel_icon_path = f"{prefix}icons/{pure_filename}_{mdl_bodygroup}.png"
    if os.path.isfile(f"gh-pages/{rel_icon_path}"): # Pre-generated icons
        util.debug(f"[weaponicon]     {rel_icon_path} is cached!","weaponicon","OKCYAN")
        return f"{util.asset_prefix()}{rel_icon_path}"

    if eng is None:
        return ""

    # Get SMD file
    bodygroupmap_path = f"{prefix}decompiled/{pure_filename}.json"
    if not os.path.isfile(bodygroupmap_path):
        return ""
    if bodygroupmap_path not in BODYGROUP_MAPPINGS:
        BODYGROUP_MAPPINGS[bodygroupmap_path] = json.loads(util.read(bodygroupmap_path))
    smd_file = BODYGROUP_MAPPINGS[bodygroupmap_path].get(mdl_bodygroup)
    if not smd_file:
        return ""
    smd_path = f"{prefix}decompiled/{smd_file}"

    # NOTE pyassimp crashes if a triangle has more than 1 material!
    if smd_path == "decompiled/w_crossbow_reference.smd" and os.path.isfile(smd_path):
        util.write(smd_path, util.read(smd_path).replace(" dirtmap",""))

    util.debug(f"[weaponicon] {"✓" if os.path.isfile(smd_path) else "✗"} {smd_path} : {mdl_bodygroup}","weaponicon","OKBLUE")

    # Convert SMD => OBJ
    obj_path = f"{prefix}decompiled/{pure_filename}_{mdl_bodygroup}.obj"
    if not _convert_smd_to_obj(smd_path, obj_path):
        return ""

    # Generate thumbnail using F3D
    os.makedirs(f"./gh-pages/{prefix}icons", exist_ok=True)
    util.log(f"Generating thumbnail of {obj_path}")
    eng.scene.clear()
    eng.scene.add(obj_path)
    eng.interactor.trigger_command("set_camera isometric")
    eng.window.render_to_image(no_background=True).save(f"./gh-pages/{rel_icon_path}")
    return f"{util.asset_prefix()}{rel_icon_path}"

# Will not be implenenting custom attributes since attributes are already inaccurate. Won't bother adding more info to such a thing.
def shared_parse_weapon_attrs(weapon_data: WeaponData, pap_key:str="") -> WeaponAttributes:
    attributes: WeaponAttributes = defaultdict(list)
    if f"{pap_key}attributes" in weapon_data:
        _attrs=weapon_data[f"{pap_key}attributes"].split(";")
        for index, value in zip(_attrs[0::2],_attrs[1::2],strict=True):
            if index.strip() in items_game["attributes"]:
                attribute_data = items_game["attributes"][index.strip()]
                if "hidden" in attribute_data and attribute_data["hidden"]=="1":
                    continue
                if "description_string" in attribute_data:
                    desc_str = attribute_data["description_string"].strip("#")
                    attr_type = attribute_data["effect_type"]
                    # some of these calculations may be incorrect
                    val_str = ""
                    if attribute_data["description_format"] == "value_is_percentage":
                        val_str = str(int((float(value)*100)-100))
                    elif attribute_data["description_format"] == "value_is_inverted_percentage":
                        val_str = str(-int((float(value)*100)-100))
                    elif attribute_data["description_format"] == "value_is_additive_percentage":
                        val_str = str(int(float(value)*100))
                    elif attribute_data["description_format"] == "value_is_additive":
                        val_str = value
                    val_str=val_str.strip()

                    if val_str != "0":
                        desc_pre = get_tf_token(desc_str)
                        if desc_pre is not None:
                            desc = desc_pre.replace("%s1", val_str)
                        else:
                            desc = f"{val_str} {desc_str}"
                        attributes[attr_type].append(desc)
    return attributes

def shared_parse_weapon_icon(weapon_data: WeaponData, weapon_name:str, pap_key:str="")->str:
    icon = ""
    if weapon_name == "Wrench":
        path = "models/weapons/c_models/c_wrench/c_wrench.mdl"
        pure_filename:str = path.split("/")[-1].split(".")[0]
        icon = generate_weapon_icon(weapon_data,weapon_name,pure_filename,prefix="tf_")
    elif f"{pap_key}model_weapon_override" in weapon_data:
        if weapon_data[f"{pap_key}model_weapon_override"]!="models/empty.mdl":
            pure_filename = weapon_data[f"{pap_key}model_weapon_override"].split("/")[-1].split(".")[0]
            if os.path.isfile(f"decompiled/{pure_filename}.json"): # only generate icon if decompiled data exists
                icon = generate_weapon_icon(weapon_data,weapon_name,pure_filename,bodygroup_prefix=pap_key)
            elif os.path.isfile(f"tf_decompiled/{pure_filename}.json"): # only generate icon if decompiled data exists
                icon = generate_weapon_icon(weapon_data,weapon_name,pure_filename, prefix="tf_",bodygroup_prefix=pap_key)
            else:
                if util.CURRENT_LANG == "en":
                    util.log(f"[Weapon] Skipping thumbnail generation: bodygroup mappings missing for {pure_filename}","WARNING")
    else:
        if f"{pap_key}index" in weapon_data and weapon_data[f"{pap_key}index"] in indexmapping:
            path = indexmapping[weapon_data[f"{pap_key}index"]]
            pure_filename = path.split("/")[-1].split(".")[0]
            icon = generate_weapon_icon(weapon_data,weapon_name,pure_filename,prefix="tf_",bodygroup_prefix=pap_key)
        if not icon and f"{pap_key}classname" in weapon_data and weapon_data[f"{pap_key}classname"] in modelmapping:
            path = modelmapping[weapon_data[f"{pap_key}classname"]]
            pure_filename = path.split("/")[-1].split(".")[0]
            icon = generate_weapon_icon(weapon_data,weapon_name,pure_filename,prefix="tf_",bodygroup_prefix=pap_key)
    return icon

# CONFIG ========================================================================
CFG_WEAPONS: dict[str,Any] = vdf.loads(util.read("./TF2-Zombie-Riot/addons/sourcemod/configs/zombie_riot/weapons.cfg"))["Weapons"]
COMPLETE_ITEM_MAP: dict[str,dict[str,str]] = {}
# Item blacklist for hidden items that aren't indicated as hidden
ITEM_BLACKLIST = util.load_yaml("./config/item_blacklist.yml")
INVENTORY_OBTAIN: dict[str, Any] = (
    (util.load_yaml("./config/inventory_obtain.yml") or {})
    if os.path.isfile("./config/inventory_obtain.yml")
    else {}
) # type: ignore[assignment]
FACTION_MAPPINGS = {
    "1": "Expidonsa",
    "2": "Grunwald",
    "3": "Vesta",
    "4": "Psychic Warlord",
    "5": "Dweller"
}
ARCHETYPE_MAPPINGS = defaultdict(int, {
    "0": "",

    "1": "Artillery",       # 1 Explosives, Heavy AOE Focus
    "2": "Deadeye",         # 2 Sniper, Slow/High Damage at a Range
    "3": "Charger",         # 3 Shotgun, Slow Fire Rate/Short Range
    "4": "Tactician",       # 4 Pistol/SMG, Fast Fire Rate/Medium Range
    "5": "Hunter",          # 5 Stickybomb, Trap Focus

    "6": "Drone Magic",     # 6 High lifetime projectiles or summoning, Skulls/Drone/Nerco
    "7": "Splash Magic",    # 7 Heavy AOE Focus
    "8": "Rapid Magic",     # 8 High Fire Rate
    "9": "Power Magic",     # 9 Low Fire Rate
    "10": "Hexing Magic",   # 10 Elemental/Debuff Focus

    "11": "Ambusher",       # 11 Knifes, Focus on hitting correct timing
    "12": "Duelist",        # 12 Survival focus
    "13": "Defender",       # 13 Tank focus
    "14": "Lord",   		# 14 Long range focus
    "15": "Crusher",    	# 15 AOE focus
    "16": "Combatant",  	# 16 DPS focus

    "17": "Medical",    	# 17 Healing focus
    "18": "Mechanic",   	# 18 Building focus
    "19": "Buffer", 	    # 19 Buffing focus
    "20": "Debuffer",	    # 20 Debuff focus

    "21": "Fallen Warrior"  # 21 Special
})

def _translate_category(cat: str) -> str:
    tr = util.get_key(cat, silent=True)
    if tr != cat:
        return tr
    ui_key = f"CAT_{cat}"
    if ui_key in util.UI_PHRASES:
        return util.ui(ui_key)
    return cat

def _translate_label(raw: str) -> str:
    if not raw:
        return ""
    return util.get_key(raw, silent=True)

def _get_inventory_obtain_desc(raw_name: str, en_name: str, textstore: str = "") -> str:
    for candidate in (raw_name, en_name, textstore):
        if candidate and candidate in INVENTORY_OBTAIN:
            entry = INVENTORY_OBTAIN[candidate]
            if isinstance(entry, dict):
                val = entry.get(util.CURRENT_LANG) or entry.get("en") or ""
            elif isinstance(entry, str):
                val = entry
            else:
                val = ""
            if val and val.strip():
                return val.strip().replace("\\n", "\n")
    return ""

def _find_to_obtain(raw_name: str, en_name: str, textstore: str = "") -> dict[str, Any] | None:
    for candidate in (raw_name, en_name, textstore):
        if candidate and candidate in COMPLETE_ITEM_MAP:
            return COMPLETE_ITEM_MAP[candidate]
    return None

def _find_first_unlocked_pap(weapon_data: WeaponData) -> int | None:
    tiers: list[int] = []
    for key in weapon_data.keys():
        if key.startswith("pap_") and (key.endswith("_index") or key.endswith("_classname")):
            parts = key.split("_")
            if len(parts) >= 3 and parts[1].isdigit():
                tiers.append(int(parts[1]))
    return min(tiers) if tiers else None

# MAIN ========================================================================
g_tags:list[str] = []
class Weapon:
    def __init__(self, weapon_name: str, weapon_data: WeaponData, allow_icon: bool = True):
        self.RAW_NAME:str = weapon_name
        self.NAME:str = util.get_key(weapon_name, silent=True)
        self._WEAPON_DATA:WeaponData=weapon_data
        self._ALLOW_ICON:bool = allow_icon
        self.WEAPON_ID:str = util.id_from_str(weapon_name, 3) # override hexdigest because Ancestor Launcher and The Ritualist had same ids
        self.IS_HIDDEN:bool = weapon_data["hidden"]=="1" if "hidden" in weapon_data else False

        self.taglist:list[str] = [] if "tags" not in weapon_data else weapon_data["tags"].split(",") if "," in weapon_data["tags"] else weapon_data["tags"].split(";")
        self.tags:str = " ".join(f"{tag}" for tag in self.taglist if len(tag)>2)

        self.author:str = util.ui("BY_AUTHOR", author=weapon_data["author"]) if "author" in weapon_data else ""

        raw_cost = weapon_data.get("cost", "0")
        self.cost:str = util.ui("FREE") if raw_cost=="0" else f"${raw_cost}"

        self.description:str = util.get_key(weapon_data["desc"]).replace("\\n","\n").replace("\n-","\n - ") if "desc" in weapon_data else ""
        if "extra_desc" in weapon_data:
            extra_desc = util.get_key(weapon_data["extra_desc"]).replace("\\n","\n").replace("\n-","\n - ")
            if extra_desc:
                self.description = f"{self.description}\n{extra_desc}" if self.description else extra_desc
        self.description = sub(r"(?m)^(\s*)-(?=[^\d\s-])", r"\1- ", self.description)

        self.obtain_desc:str = ""
        self.to_obtain:dict[str,Any] | None = None

        first_unlock = _find_first_unlocked_pap(weapon_data)
        self.is_locked:bool = (
            first_unlock is not None
            and "index" not in weapon_data
            and "classname" not in weapon_data
            and "weaponkit" not in weapon_data
        )
        if self.is_locked and first_unlock is not None:
            unlock_msg = util.ui("UNLOCKED_AT_PAP", tier=first_unlock)
            self.description = f"{self.description}\n{unlock_msg}" if self.description else unlock_msg

        self.lvl:str = weapon_data["level"] if "level" in weapon_data else ""

        self.faction:str = _translate_label(FACTION_MAPPINGS[weapon_data["weapon_faction"]]) if "weapon_faction" in weapon_data else ""

        raw_arch = ARCHETYPE_MAPPINGS[weapon_data["weapon_archetype"]] if "weapon_archetype" in weapon_data else ""
        self.archetype:str = _translate_label(str(raw_arch)) if raw_arch else ""

        self.attributes: WeaponAttributes = shared_parse_weapon_attrs(weapon_data)

        self.icon:str = shared_parse_weapon_icon(weapon_data, weapon_name) if self._ALLOW_ICON else ""

        self.parse_enhancements()


    def parse_enhancements(self):
        """
        pap_#_pappaths define how many paps you can choose from below ("2" paths on "PaP 1" allows you to choose between "PaP 2" and "PaP 3")
        pap_#_papskip Skips a number of paps to choose ("1" skip on "PaP 1" allows you to choose "PaP 3" instead)
        """
        self.subweapons: SubweaponList = {
            "name": util.ui("WEAPON_ENHANCEMENTS"),
            "items": []
        }
        pap_idx = 0
        def item_block(parent_pap: WeaponPap | WeaponPap_Dummy, idx:int, output: SubweaponList) -> dict[str,Any]:
            for _ in range(int(parent_pap.pappaths)):
                idx += 1
                pd = WeaponPap(self.RAW_NAME,self._WEAPON_DATA,idx,allow_icon=self._ALLOW_ICON)
                if pd.valid:
                    if pd.pappaths!="0":
                        pd.subweapons = item_block(pd, idx+int(pd.papskip), defaultdict(list))
                    output["items"].append(pd)
            return output

        init_pap_paths = defaultdict(int,self._WEAPON_DATA)["pappaths"] or 1
        self.subweapons["items"] = item_block(WeaponPap_Dummy(init_pap_paths), pap_idx, defaultdict(list))["items"]
        if len(self.subweapons["items"])==0:
            self.subweapons = {}

    def add_global_tags(self):
        for tag in self.taglist:
            if tag.capitalize() not in g_tags and tag not in g_tags and len(tag)>2:
                g_tags.append(tag)

    def __json__(self) -> dict[str, Any]:
        data: dict[str, Any] = {
            "type": getattr(self,"type","weapon"),
            "tags": self.tags.split(),
            "name": self.NAME,
            "raw_name": self.RAW_NAME,
            "wid": self.WEAPON_ID,
            "description": self.description,
            "author": self.author,
            "lvl": self.lvl,
            "cost": self.cost,
            "rawcost": self._WEAPON_DATA.get("cost", "0"),
            "is_hidden": self.IS_HIDDEN,
            "is_locked": self.is_locked,
            "icon": self.icon,
            "faction": self.faction,
            "archetype": self.archetype,
            "attributes": self.attributes,
            "subweapons": getattr(self, "subweapons", {}) # kit weps, enhancements
        }
        if self.obtain_desc:
            data["obtain_desc"] = self.obtain_desc
        if self.to_obtain:
            data["to_obtain"] = self.to_obtain
        return data

class WeaponPap:
    def __init__(self, weapon_name:str, weapon_data: WeaponData, idx: int, allow_icon: bool = True):
        self._WEAPON_DATA:WeaponData=weapon_data
        self._WEAPON_DATA_DF:WeaponData=defaultdict(str,weapon_data)

        pap_key = f"pap_{idx}_"
        key_desc = pap_key+"desc"
        has_pap_data = any(
            f"{pap_key}{field}" in weapon_data
            for field in ("desc", "cost", "custom_name", "classname")
        )
        util.debug(f"Parsing {weapon_name} {pap_key}","weaponpap")
        if has_pap_data:
            self.tags:str = "" if pap_key+"tags" not in weapon_data else " ".join(f"#{tag}" for tag in weapon_data[pap_key+"tags"].split(";") if tag != "")
            raw_cost = weapon_data.get(f"{pap_key}cost", "")
            self.cost:str = f"${raw_cost}" if raw_cost != "" else ""
            self.rawcost:str = raw_cost

            raw_pap_name = weapon_name if pap_key + "custom_name" not in weapon_data else weapon_data[pap_key + "custom_name"]
            self.RAW_NAME:str = raw_pap_name
            self.NAME:str = util.get_key(raw_pap_name, silent=True)

            self.description:str = util.get_key(weapon_data[key_desc]).replace("\\n","\n").replace("\n-","\n - ") if key_desc in weapon_data else ""
            self.description = sub(r"(?m)^(\s*)-(?=[^\d\s-])", r"\1- ", self.description)

            first_unlock = _find_first_unlocked_pap(weapon_data)
            has_weapon_entity = (f"{pap_key}index" in weapon_data) or (f"{pap_key}classname" in weapon_data)
            self.is_locked:bool = (
                not has_weapon_entity
                and first_unlock is not None
                and idx < first_unlock
            )
            if self.is_locked and first_unlock is not None:
                unlock_msg = util.ui("UNLOCKED_AT_PAP", tier=first_unlock)
                self.description = f"{self.description}\n{unlock_msg}" if self.description else unlock_msg

            self.attributes: WeaponAttributes = shared_parse_weapon_attrs(weapon_data, pap_key)

            self.faction:str = _translate_label(FACTION_MAPPINGS[weapon_data[f"{pap_key}weapon_faction"]]) if f"{pap_key}weapon_faction" in weapon_data else ""
            
            raw_arch = ARCHETYPE_MAPPINGS[weapon_data[f"{pap_key}weapon_archetype"]] if f"{pap_key}weapon_archetype" in weapon_data else ""
            if raw_arch == 0:
                if util.CURRENT_LANG == "en":
                    util.log(f"{weapon_name} has malformed key {f"{pap_key}weapon_archetype"}: {weapon_data[f"{pap_key}weapon_archetype"]}","FAIL")
                self.archetype=""
            else:
                self.archetype = _translate_label(str(raw_arch)) if raw_arch else ""

            self.icon:str = shared_parse_weapon_icon(weapon_data, weapon_name, pap_key) if allow_icon else ""

            self.papskip:str = self._WEAPON_DATA_DF[f"{pap_key}papskip"] or "0"
            self.pappaths:str = self._WEAPON_DATA_DF[f"{pap_key}pappaths"] or "1"
            self.extra_desc:str = self._WEAPON_DATA_DF[f"{pap_key}extra_desc"].replace("\\n","\n")

            self.subweapons: SubweaponList = {}

        self.valid:bool = has_pap_data

    def __json__(self) -> dict[str,Any]:
        return {
            "type": "weaponpap", # items.js directly shows nested subweapons if type=="weaponpap"
            "tags": self.tags.split(),
            "name": self.NAME,
            "raw_name": self.RAW_NAME,
            "description": self.description,
            "cost": self.cost,
            "rawcost": self.rawcost,
            "is_locked": self.is_locked,
            "icon": self.icon,
            "faction": self.faction,
            "archetype": self.archetype,
            "attributes": self.attributes,
            "subweapons": self.subweapons
        }

class WeaponPap_Dummy:
    def __init__(self, init_pap_paths:int):
        self.papskip:str = "0"
        self.pappaths:int = init_pap_paths

class GenericItem:
    def __init__(self, item_data: dict[str,Any]):
        self.is_item_category:bool="enhanceweapon_click" not in item_data and "cost" not in item_data
        self.is_weapon:bool=(("desc" in item_data) or ("author" in item_data)) and "weaponkit" not in item_data
        self.is_weapon_kit:bool="weaponkit" in item_data
        self.is_trophy:bool="desc" in item_data and "visual_desc_only" in item_data
        self.is_text:bool=("whiteout" in item_data) and (item_data["whiteout"] == "1")
        self.is_category:bool="author" not in item_data and ("filter" in item_data or "nokit" in item_data) and not self.is_text

def item_block(key:str, data:dict[str,Any], output:dict[str,Any], type_override:str) -> dict[str,Any]:
    if ("hidden" not in data) or key=="Koshi's Goods":
        if key=="Koshi's Goods":
            output["$description"] = [
                util.ui("KOSHI_GOODS_DESC")
            ]
        for item in data:
            item_data = data[item]
            itm = GenericItem(item_data)
            if item in ITEM_BLACKLIST:
                continue
            if itm.is_trophy:
                en_name = util.get_key(item, silent=True, lang="en")
                name = util.get_key(item, silent=True)
                trophy: dict[str, Any] = {
                    "type": "trophy",
                    "name": name,
                    "raw_name": en_name,
                    "wid": util.id_from_str(en_name),
                    "tags": [],
                    "description": util.get_key(item_data["desc"], silent=True),
                    "wtags": "",
                    "wcfghidden": "",
                }
                if item in COMPLETE_ITEM_MAP:
                    trophy["to_obtain"] = COMPLETE_ITEM_MAP[item]
                elif en_name in COMPLETE_ITEM_MAP:
                    trophy["to_obtain"] = COMPLETE_ITEM_MAP[en_name]
                output["$items"].append(trophy)
            elif itm.is_weapon:
                override_keys = type_override.split(",") if type_override else []
                item_type = override_keys[0] if override_keys and len(override_keys[0]) > 0 else "weapon"
                wep = Weapon(item, item_data, allow_icon=(item_type == "weapon"))
                if item_type != "weapon":
                    wep.type = item_type # type:ignore[w]
                if "nohide" in override_keys:
                    wep.IS_HIDDEN = False
                if getattr(wep, "type", "weapon") == "inventory":
                    en_name = util.get_key(item, silent=True, lang="en")
                    textstore = item_data.get("textstore", "")
                    wep.obtain_desc = _get_inventory_obtain_desc(item, en_name, textstore)
                    wep.to_obtain = _find_to_obtain(item, en_name, textstore)
                wep.add_global_tags()
                output["$items"].append(wep)
            elif itm.is_weapon_kit:
                kit = Weapon(item, item_data, allow_icon=False)
                if (override_keys := type_override.split(",")):
                    kit.type = override_keys[0]
                kit.add_global_tags()
                kit.subweapons["name"] = util.ui("KIT_ITEMS")
                kit.subweapons["items"] = []

                # kit items (has pap or delayed unlock without base index/desc)
                for k,v in item_data.items():
                    if isinstance(v, dict) and (GenericItem(v).is_weapon or any(sk.startswith("pap_") for sk in v)):
                        kit.subweapons["items"].append(Weapon(k,v))

                output["$items"].append(kit)
            elif item[0].isupper() and itm.is_category or "Perks" in item: # unneeded data is always lowercase...
                prev_override = type_override
                if item == "Level Perks":
                    type_override = "perk"
                elif item == "Barracks Civilization":
                    type_override = "barrack"
                elif item == "Weapon Kits":
                    type_override = "weaponkit"
                elif key == "Koshi's Goods":
                    type_override = "upgrade,nohide"
                display_cat = _translate_category(item)
                output[display_cat] = item_block(item, item_data, defaultdict(list),type_override)
                type_override = prev_override
            elif "Trophies" == item:
                display_cat = _translate_category(item)
                output[display_cat] = item_block(item, item_data, defaultdict(list), "")
            elif "Inventory" == item:
                display_cat = _translate_category(item)
                output[display_cat] = item_block(item, item_data, defaultdict(list), "inventory")
            elif type_override == "inventory" and isinstance(item_data, dict) and not itm.is_text:
                display_cat = _translate_category(item)
                output[display_cat] = item_block(item, item_data, defaultdict(list), type_override)
            elif itm.is_text: # Text shown in menu
                output["$description"].append(util.get_key(item, silent=True).replace("\\n", "<br>"))
    return output

def build():
    global COMPLETE_ITEM_MAP, g_tags
    out = util.out_dir()
    util.log(f"[{util.CURRENT_LANG}] Parsing Weapon List...")
    COMPLETE_ITEM_MAP = json.loads(util.read(f"{out}/data/complete_item_map.json"))
    g_tags = []

    WEAPONSDATA: dict[str, Any] = {}
    type_override = ""
    for item_category in CFG_WEAPONS.keys():
        if GenericItem(CFG_WEAPONS[item_category]).is_item_category:
            if item_category == "Upgrades":
                type_override = "upgrade"
            output = item_block(item_category, CFG_WEAPONS[item_category], defaultdict(list), type_override)
            type_override = ""
            if output: # no empty categories
                display_cat = _translate_category(item_category)
                WEAPONSDATA[display_cat] = output

    WEAPONSDATA["$gtags"] = g_tags

    util.write(f"{out}/data/items.json", json.dumps(WEAPONSDATA,indent=2))
