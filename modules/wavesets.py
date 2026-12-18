# Parse all NPCs & Wavesets
import util
import os
import subprocess
import pathlib
import json
import time
import modules.shared
import modules.encounters
import vdf
from collections import defaultdict
from datetime import datetime
from typing import Any
from copy import deepcopy

"""
TODO
[ ] Complete const2 support
[ ] Include main music parts somehow
"""

# General ================================
def get_property_mappings() -> dict[str, Any]:
    return {
        "is_boss": {
            "0": "", # used in rogue??? why..
            "1": util.ui("PROP_BOSS"),
            "2": util.ui("PROP_RAID_PREP"),
            "3": util.ui("PROP_RAID_NOPREP"),
            "4": "" # unknown, used in bossrush
        },
        "is_outlined": util.ui("PROP_OUTLINE"),
        "force_scaling": util.ui("PROP_FORCE_SCALING"),
        "is_health_scaling": util.ui("PROP_HEALTH_SCALING"),
        "is_immune_to_nuke": "" # deprecated => hidden
    }

MULTIPLIER_MAPPINGS = {
    "extra_melee_res": "☛",
    "extra_ranged_res": "➶",
    "extra_speed": "↗",
    "extra_damage": "⚔",
    "extra_size": "⤡",
}

PATH_NPC = "./TF2-Zombie-Riot/addons/sourcemod/scripting/zombie_riot/npc/"

waveset_cache: dict[str,dict[str,Any]] = {}
NPCS_BY_FILENAME: dict[str, modules.shared.BaseNPC] = {}
NPCS_BY_CATEGORY: dict[str, list[modules.shared.BaseNPC]] = {}
DEFAULT_CASH_BY_WAVE: list[str] = []
DEFAULT_MISSION_CLIENT: str = ""
MUSIC_BY_TITLE: dict[str, Any] = {}
ARTIFACTS: dict[str, dict[str, Any]] = {}
COMPLETE_ITEM_MAP: dict[str, dict[str, Any]] = {}

def parse_all_npcs() -> tuple[dict[str, modules.shared.BaseNPC], dict[str, list[modules.shared.BaseNPC]]]:
    npc_by_file: dict[str,modules.shared.BaseNPC] = {}
    npc_by_category: dict[str,list[modules.shared.BaseNPC]] = {}

    def map_to_dummy(key, dummy, npc_obj, idx):
        ref = getattr(npc_obj, key)
        setattr(dummy,key,ref[min(len(ref)-1,idx)])

    for file in pathlib.Path(PATH_NPC).glob('**/*'):
        if os.path.isfile(file.absolute()):
            npc_obj = modules.shared.BaseNPC(str(file.absolute()))
            if not npc_obj.HIDDEN:
                plugin_name = npc_obj.plugin
                if type(plugin_name) is list:
                    # Unpack filetype: multi / shared
                    for i,pn in enumerate(plugin_name):
                        dummy = deepcopy(npc_obj)

                        dummy.plugin: str | list[str] = []
                        dummy.category: str | list[str] = []
                        dummy.flags: str | list[str] | list[list[str]] = []
                        dummy.health: str | list[str] | dict[str,str] = []

                        if npc_obj.filetype == "shared":
                            dummy.health = npc_obj.health[min(len(npc_obj.health)-1,i)]
                        else:
                            dummy.health = npc_obj.health

                        [map_to_dummy(k, dummy, npc_obj, i) for k in [
                            "plugin",
                            "category",
                            "flags"
                        ]]

                        npc_by_file[pn] = dummy
                        if dummy.category not in npc_by_category:
                            npc_by_category[dummy.category] = []

                        npc_by_category[dummy.category].append(dummy)
                else:
                    # filetype: single
                    npc_by_file[plugin_name] = npc_obj
                    if npc_obj.category not in npc_by_category:
                        npc_by_category[npc_obj.category]=[]
                    npc_by_category[npc_obj.category].append(npc_obj)

    if "npcs" in util.DEBUG and util.CURRENT_LANG == "en":
        util.write("npc_data.json",json.dumps(npc_by_file,indent=2))

    return npc_by_file, npc_by_category

def parse_default_cash():
    return util.normalize_whitespace(util.read("TF2-Zombie-Riot/addons/sourcemod/scripting/zombie_riot/zr_core.sp").split("public const int DefaultWaveCash[] =\n{\n")[1].split("\n};")[0]).split(", ")

def parse_default_mission_client(): # Default for 'character_hired_by' entry
    return util.read("TF2-Zombie-Riot/addons/sourcemod/scripting/zombie_riot/zr_core.sp").split('#define DEFAULT_MISSION_CLIENT "')[1].split('"')[0]

def unique_enemy_delays(w: str) -> str:
    # Make each wave delay unique as not to lose out on info (for example if 2 enemies have same wave delay)
    # https://stackoverflow.com/questions/41941116/replace-each-occurrence-of-sub-strings-in-the-string-with-randomly-generated-val
    space = "		"

    def bl(n_w,n_dstr):
        n_dstr_ct = n_w.count(n_dstr)
        n_w = n_w.replace("{","{{").replace("}","}}") # double curly brackets get ignored by .format
        n_w = n_w.replace(f'{space}"{n_dstr}"', space+'"{}"')
        return n_w.format(*(" "*i + n_dstr for i in range(n_dstr_ct)))

    for d in range(0,4):
        if f"{d}." in w:
            for d2 in range(0,10):
                dstr = f"{d}.{d2}"
                if f"{d}.{d2}":
                    w = bl(w,dstr)
                    for d3 in range(0,10):
                        dstr = f"{d}.{d2}{d3}"
                        if dstr: w = bl(w,dstr)
    
    return w

def get_npc(plugin: str) -> dict[str, str]:
    npc_data = NPCS_BY_FILENAME[plugin]
    assert type(npc_data.flags) is list
    if "0" not in npc_data.flags and "-1" not in npc_data.flags:
        npc_flags = util.ui("FLAGS_PREFIX")
        dflags = ", ".join([lbl for item in npc_data.flags if (lbl := modules.shared.get_flag_label(item))])
        npc_flags += dflags + "  \n"
    else:
        npc_flags = ""
    return {
        "plugin": plugin,
        "flags": npc_flags,
        "description": npc_data.description
    }

def parse_wave(wave_idx: int, wave_data: dict[str, Any], auto_wave_cash: bool, return_obtainables=False):
    output:list[dict[str,Any]] = []
    output_hashes: dict[str,int] = {}
    has_cash_entry = False
    obtainables = []
    property_mappings = get_property_mappings()

    for wave_entry, wave_entry_data in wave_data.items():
        try:
            float(wave_entry)
        except ValueError:
            if wave_entry.startswith("music_"):
                if (modal := util.music_modal(wave_entry_data)):
                    MUSIC_BY_TITLE[modal["musictitle"]] = modal
                    output.append(modal)

            if wave_entry == "xp":
                output.append({
                    "type": "info",
                    "text": util.ui("WAVE_XP", xp=int(wave_entry_data)*5)
                })

            if wave_entry == "cash":
                has_cash_entry = True
                output.append({
                    "type": "info",
                    "text": util.ui("WAVE_CASH", cash=f"<span class=\"money\">{wave_entry_data}</span>")
                })

            if wave_entry == "setup":
                output.append({
                    "type": "info",
                    "text": util.ui("SETUP_TIME", time=util.as_duration(int(wave_entry_data)))
                })
            continue

        # NOTE count is no longer bold when not scaled!!
        count = "1" if wave_entry_data["count"] == "0" else wave_entry_data["count"]

        if wave_entry_data["plugin"] in NPCS_BY_FILENAME:
            npc_data = NPCS_BY_FILENAME[wave_entry_data["plugin"]]
            if (npc_data.category=="Type_Hidden") and (wave_entry_data["plugin"] not in modules.shared.NPC_WHITELIST):
                continue
        else:
            raise FileNotFoundError(f"Plugin name {wave_entry_data["plugin"]} missing!")

        try:
            npc_name = npc_data.name
            npc_raw_name = npc_data.raw_name or npc_data.name
        except AttributeError:
            npc_name = wave_entry_data["plugin"]
            npc_raw_name = wave_entry_data["plugin"]

        if "custom_name" in wave_entry_data:
            npc_raw_name = wave_entry_data["custom_name"]
            npc_name = util.get_key(wave_entry_data["custom_name"], silent=True)

        if npc_data.obtain_item:
            obtainables.append({
                "item": npc_data.obtain_item,
                "npc_name": npc_name,
                "npc_raw_name": npc_raw_name,
            })

        dd = defaultdict(str, wave_entry_data)
        npc_name_prefix = ""
        # Health data
        extra_info:str = ""
        if "health" in wave_entry_data:
            extra_info += f" {util.format_num(wave_entry_data["health"])}HP"
        elif npc_data:
            if type(npc_data.health) is dict:
                if len(dd["data"])>0 and npc_data.has_prefix_logic:
                    data_key = wave_entry_data["data"]

                    # prefixes (logic carried over from zr code)
                    carrier = data_key[0] == "R"
                    elite = (not carrier) and data_key[0] # If first char isn't R but data exists

                    data_key = "carrier" if carrier else ("elite" if elite else "default" if (npc_name_prefix:="!c") else None)
                    if data_key is None:
                        util.log("NPC data_key is somehow None!","FAIL")
                        raise Exception

                    if data_key not in npc_data.health and "any" in npc_data.health:
                        data_key = "any"
                    elif data_key not in npc_data.health:
                        data_key = "default"

                    prefix_raw = wave_entry_data["data"].capitalize()
                    npc_name_prefix += util.get_key(prefix_raw, silent=True) + " "
                    util.debug(f"Parsing HP Value {npc_data.health} DATA value {wave_entry_data["data"]} CHOSEN value {data_key}", "npcs", "OKCYAN")
                    h = f" {npc_data.health[data_key.lower()]}"
                else:
                    h = npc_data.health["default"]

                extra_info += f" {util.format_num(h)}HP"
            else:
                extra_info += f" {npc_data.health}"
        else:
            extra_info += " ?HP"

        npc_css_class = ""
        npc_extra_flags: list[str] = []

        cases = {
            "MVM_CLASS_FLAG_SUPPORT": util.cfgtoint(dd["is_boss"]) < 2 and (dd["ignore_max_cap"]=="1" or dd["team_npc"]=="2" or dd["is_static"]=="1"),
            "MVM_CLASS_FLAG_MINIBOSS": (util.cfgtoint(dd["is_boss"]) or util.cfgtoint(dd["is_outlined"])),
            "MVM_CLASS_FLAG_ALWAYSCRIT": util.cfgtofloat(dd["extra_melee_res"],1.0)<1.0 or \
                        util.cfgtofloat(dd["extra_ranged_res"],1.0)<1.0 or \
                        util.cfgtofloat(dd["extra_speed"],1.0)>1.0 or \
                        util.cfgtofloat(dd["extra_damage"],1.0)>1.0 or \
                        util.cfgtofloat(dd["extra_thinkspeed"],1.0)>1.0 or \
                        util.cfgtoint(dd["is_boss"])>1
        }
        if npc_data:
            for flag,case_ in cases.items():
                if case_ and (flag not in npc_data.flags):
                    lbl = modules.shared.get_flag_label(flag)
                    if lbl:
                        extra_info += f" {lbl}"
                    npc_css_class += f" {modules.shared.FLAG_CSS[flag]}"
                    npc_extra_flags.append(flag)
        else:
            for flag,case_ in cases.items():
                if case_:
                    lbl = modules.shared.get_flag_label(flag)
                    if lbl:
                        extra_info += f" {lbl}"
                    npc_css_class += f" {modules.shared.FLAG_CSS[flag]}"
                    npc_extra_flags.append(flag)

        # (in code) Predefined NPC flags (plugin_name.sp data.Flags=<x>)
        desc = ""
        if npc_data:
            for flag in npc_data.flags:
                if flag != "0" and flag != "-1":
                    lbl = modules.shared.get_flag_label(flag)
                    if lbl:
                        extra_info += f" {lbl}"
                    npc_css_class += f" {modules.shared.FLAG_CSS[flag]}"
                    npc_extra_flags.append(flag)

            # Get icon
            image = modules.shared.get_npc_icon(npc_data.icon)

            if npc_data.category != "Type_Hidden":
                desc = util.divfornewline(npc_data.description)
        else:
            image = "missing.png"

        for property_, val in property_mappings.items():
            if property_ in wave_entry_data:
                if type(val) is dict:
                    mapped_prop = val[wave_entry_data[property_]]
                    if mapped_prop:
                        extra_info += f" {mapped_prop}"
                else:
                    if wave_entry_data[property_] == "1" and val:
                        extra_info += f" {val}"

        for multiplier, char in MULTIPLIER_MAPPINGS.items():
            if multiplier in wave_entry_data:
                percent = float(wave_entry_data[multiplier])*100

                # NOTE in npcs.sp, <10% has .2f and >10% has .0f
                percent_text = f"{percent:.2f}"
                if float(percent_text).is_integer():
                    percent_text = int(percent)

                extra_info += f" {char} {percent_text}％"
        
        if "extra_thinkspeed" in wave_entry_data:
            percent = (1.0 / float(wave_entry_data["extra_thinkspeed"])) * 100.0
            percent_text = f"{percent:.2f}"
            if float(percent_text).is_integer():
                percent_text = int(percent)
            extra_info += f" ≫≈{percent_text}％" # rough estimate!!
            

        # Turn NPC music entries into simple text.
        music = ""
        for entry in npc_data.music_entries:
            MUSIC_BY_TITLE[entry["musictitle"]] = entry
            music += util.musicmodal_to_html(entry)

        # Add npc to wave data output for waves.js to be parsed
        npc_output = {
            "type": "npc",
            "img": image if image else "",
            "prefix": npc_name_prefix,
            "display_name": npc_name,
            "plugin_name": wave_entry_data["plugin"],
            "extra_info": extra_info + desc + music,
            "css_class": npc_css_class,
        }
        npc_hash = util.id_from_str(json.dumps(npc_output))
        npc_output["count"] = count
        npc_output["delay"] = float(wave_entry) # Budget in betting wars
        if npc_hash not in output_hashes:
            output.append(
                npc_output
            )
            output_hashes[npc_hash] = len(output)-1
        else:
            output[output_hashes[npc_hash]]["count"] = str(int(output[output_hashes[npc_hash]]["count"]) + int(npc_output["count"]))


    if (not has_cash_entry) and len(DEFAULT_CASH_BY_WAVE)>=wave_idx and auto_wave_cash:
        output.append({
            "type": "info",
            "text": util.ui("WAVE_CASH", cash=f"<span class=\"money\">{DEFAULT_CASH_BY_WAVE[wave_idx-1]}</span>")
        })

    if return_obtainables:
        return output,obtainables
    else:
        return output

def parse_waveset(file: str, data: dict[str, Any], abslink: str, name: str, desc: str) -> dict[str, Any]:
    global waveset_cache
    if file in waveset_cache:
        util.debug(f"    -> Returning cache for {file}", "wavesets", "OKCYAN")
        return {**waveset_cache[file], "desc": desc}

    wd = defaultdict(str,data)
    complete_item_display = util.get_key(wd["complete_item"], silent=True) if wd["complete_item"] else ""
    output: dict[str,Any] = {
        "waves": {},
        "music": {}, # base waveset music, not the per wave one
        "authors": {
            "npc": wd["author_npcs"],
            "format": wd["author_format"],
            "raid": wd["author_raid"]
        },
        "desc": desc,
        "item_on_win": complete_item_display,
        "fakemaxwaves": wd["fakemaxwaves"],
        "character_hired_by": wd["character_hired_by"] or DEFAULT_MISSION_CLIENT
    }

    if wd["complete_item"]:
        if wd["complete_item"] not in COMPLETE_ITEM_MAP:
            COMPLETE_ITEM_MAP[wd["complete_item"]] = {
                "name": util.abslink_to_display(abslink,name),
                "file": f"{abslink}.json"
            }
        elif util.CURRENT_LANG == "en":
            util.log(f"Duplicate complete_item {wd['complete_item']} in w:{abslink}", "WARNING")

    wave_idx = 0

    max_waves = 0 # Unused (except for assertion)
    max_waves_idx = 0
    for wave, wave_data in data.items():
        try:
            int(wave)
        except ValueError:
            continue
        max_waves=max(int(wave),max_waves)
        if len(wave_data)==0 or sum([int(util.is_float(entry)) for entry in wave_data]) == 0:
            continue
        max_waves_idx += 1
    assert max_waves!=0

    for wave, wave_data in data.items():
        try:
            int(wave)
        except ValueError:
            if wave.startswith("music_"):
                if (modal := util.music_modal(wave_data)):
                    MUSIC_BY_TITLE[modal["musictitle"]] = modal
                    output["music"][wave] = modal
            continue

        if len(wave_data)==0 or sum([int(util.is_float(entry)) for entry in wave_data]) == 0:
            continue
        wave_idx += 1
        output["waves"][wave_idx], obtainables = parse_wave(wave_idx, wave_data, bool(util.cfgtoint(wd["auto_wave_cash"])), return_obtainables=True)
        if not (abslink.startswith("zr_bossrush") or abslink.startswith("zr_summercamp")):
            for obt in obtainables:
                match_key = abslink + obt["npc_raw_name"]
                if obt["item"] not in COMPLETE_ITEM_MAP:
                    COMPLETE_ITEM_MAP[obt["item"]] = {
                        "name": f"{util.abslink_to_display(abslink,name)}|{obt["npc_name"]}",
                        "file": f"{abslink}&wv={wave_idx}",
                        "context": {
                            "match": match_key,
                            "wave_idx": wave_idx
                        }
                    }
                else:
                    item_context = COMPLETE_ITEM_MAP[obt["item"]].get("context")
                    if item_context and item_context["match"]==match_key and item_context["wave_idx"] < wave_idx:
                        COMPLETE_ITEM_MAP[obt["item"]] = {
                            "name": f"{util.abslink_to_display(abslink,name)}|{obt["npc_name"]}",
                            "file": f"{abslink}&wv={wave_idx}",
                            "context": {
                                "match": match_key,
                                "wave_idx": wave_idx
                            }
                        }
                    else:
                        if util.CURRENT_LANG == "en":
                            util.log(f"Duplicate {obt["item"]} in w:{abslink}|wv:{wave_idx}|npc:{obt["npc_raw_name"]}", "WARNING")

    waveset_cache[file] = output.copy()
    return output


# Core ================================
def parse_waveset_list_cfg(filename: str, html_mapsets: str, html_otherset: dict[str, str], filename_md: str | None = None, display_title: str | None = None) -> tuple[str, dict[str, str]]:
    if (filename not in util.WAVESETS_FILESCOPE) and len(util.WAVESETS_FILESCOPE)>0:
        util.log(f"{filename} not in FILESCOPE", "OKBLUE")
        return html_mapsets, html_otherset
    WAVESETLIST_RAW = util.read(f"./TF2-Zombie-Riot/addons/sourcemod/configs/zombie_riot/{filename}")
    WAVESETLIST_DATA: dict[str,Any] = vdf.loads(WAVESETLIST_RAW) # type:ignore[w]
    WAVESETLIST_TYPE = list(WAVESETLIST_DATA.keys())[0]

    if (WAVESETLIST_TYPE not in util.WAVESETS_TYPESCOPE) or (filename.endswith("_.cfg") and filename != "maps/vsh_.cfg"):
        if util.CURRENT_LANG == "en":
            util.log(f"Unsupported waveset cfg {filename}!","WARNING")
        return html_mapsets, html_otherset

    util.log(f"Parsing waveset list cfg: {filename}")

    if WAVESETLIST_TYPE in ["Setup", "Custom"]:
        html_waveset, html_mapsets = parse_common(WAVESETLIST_DATA, filename, html_mapsets)
    elif WAVESETLIST_TYPE == "Betting":
        html_waveset, html_mapsets = parse_betting(filename, WAVESETLIST_RAW, html_mapsets)
    else:
        if WAVESETLIST_TYPE not in html_otherset:
            html_otherset[WAVESETLIST_TYPE] = ""
        if WAVESETLIST_TYPE == "Rogue":
            html_waveset, html_otherset[WAVESETLIST_TYPE] = parse_rogue(filename, WAVESETLIST_DATA, html_otherset[WAVESETLIST_TYPE])
        elif WAVESETLIST_TYPE == "Construction":
            html_waveset, html_otherset[WAVESETLIST_TYPE] = parse_const(filename, WAVESETLIST_DATA, html_otherset[WAVESETLIST_TYPE])
        else:
            util.log(f"UNSUPPORTED WAVESETLIST_TYPE: {WAVESETLIST_TYPE}", "FAIL")
            exit()

    out = util.out_dir()
    if not filename_md:
        if "maps" in filename:
            filename_md = f"{out}/{filename.split("/")[-1].replace(".cfg","")}.html"
        else:
            raise NotImplementedError("UNTESTED")
    name = display_title or filename_md.split("/")[-1].replace(".html","")
    if not display_title and "maps" not in filename:
        name=name.title()
    util.write(filename_md, util.fill_template(html_waveset,{"wavesetlistname":name}))
    return html_mapsets, html_otherset

# Parsing code for each waveset type ================================
### Common ###
def parse_common(cfg: dict[str, Any], filename: str, html_mapsets: str):
    map_mode = "maps" in filename # Is map specific config?
    waveset_list: dict[str,Any] = cfg[list(cfg.keys())[0]] # data of cfg file
    [(waveset_list := waveset_list["Setup"]) for _ in range(2) if "Setup" in waveset_list]

    wavesetlist_html = ""
    wavesets_json: dict[str,dict[str,Any]] = {}

    if "Waves" in waveset_list: # list of wavesets
        wavesets = waveset_list["Waves"]
        # Outline
        wavesetlist_html += "<ul>"
        for waveset_name in wavesets:
            display_wname = util.get_key(waveset_name, silent=True)
            link = util.absolute_link(filename, waveset_name)
            wavesetlist_html += f"<li><a href=\"waveset_viewer{util.FILEEND}?w={link}\">{display_wname}</a></li>"
        wavesetlist_html += "</ul>"
        if map_mode:
            n = filename.split("/")[-1].replace(".cfg","")
            html_mapsets += f"<li><a href=\"{n}{util.FILEEND}\">{n}</a></li>"

        # Modifier outline
        if "Modifiers" in waveset_list:
            wavesetlist_html += f"<h2>{util.ui('MODIFIERS')}</h2>"
            for modifier in waveset_list["Modifiers"]:
                data = waveset_list["Modifiers"][modifier]
                desc = util.get_key(data["desc"]).replace("\\n","\n")
                lvl = round(float(data["level"])*1000)
                context = {
                    "name": util.get_key(modifier, silent=True),
                    "data_modifier": f"<div>{util.ui('LEVEL_VAL', lvl=lvl)}</div>{util.divfornewline(desc)}"
                }
                wavesetlist_html += util.render_template("templates/waveset/modifier_preview.html", context)

        # Data
        for waveset_name in wavesets:
            waveset_file = wavesets[waveset_name]["file"]
            display_wname = util.get_key(waveset_name, silent=True)
            util.log(f"    {waveset_name}{" "*(max(1, 35-len(waveset_name)))}| {waveset_file}")
            wave_cfg = util.read(f"./TF2-Zombie-Riot/addons/sourcemod/configs/zombie_riot/{waveset_file}.cfg")

            wave_cfg = unique_enemy_delays(wave_cfg)

            WAVESET_DATA: dict[str,Any] = vdf.loads(wave_cfg)["Waves"]

            if "desc" in wavesets[waveset_name]:
                waveset_desc_key = wavesets[waveset_name]["desc"]
                desc = util.get_key(waveset_desc_key).replace("\\n","  \n")
                if desc == "":
                    desc = waveset_desc_key.replace("\\n","  \n")
            else:
                desc = ""
            util.debug(f"Adding waveset {waveset_name} to {filename}","wavesets","OKCYAN")
            mn = parse_waveset(waveset_file, WAVESET_DATA, util.absolute_link(filename,waveset_name), display_wname, desc)
            mn["name"] = display_wname
            wavesets_json[waveset_name] = mn
    else:
        util.log(f"{filename} - No 'Waves' key found!","FAIL")
        raise Exception

    out = util.out_dir()
    for f_waveset, f_data in wavesets_json.items():
        util.write(f"{out}/wavesets/{util.absolute_link(filename,f_waveset)}.json", json.dumps(f_data,indent=2))

    context = { # startcash, wavesetlistdata
        "startcash": waveset_list["cash"],
        "wavesetlistdata": wavesetlist_html
    }
    HTML_WAVESET_LIST = util.render_template(f"templates/waveset/{"mapset_overview" if map_mode else "waveset_list"}.html", context)
    return HTML_WAVESET_LIST, html_mapsets


#### ZR: Special Maps ####
def parse_betting(name: str, data_raw: str, html_mapsets:str) -> tuple[str, str]: # zr_bettingwars
    data: dict[str,Any] = vdf.loads(unique_enemy_delays(data_raw))

    # Generate a table out of data
    bettingdata = f"<table><tr><th>{util.ui('BETTING_BUDGET')}</th><th>{util.ui('BETTING_COUNT')}</th><th>{util.ui('BETTING_NPC')}</th></tr>"
    output = parse_wave(0, data["Betting"]["Waves"]["Freeplay"], False)
    for entry in output:
        if entry["type"] == "npc":
            context = {
                "npc_icon": util.html_img(entry["img"]),
                "npc_name": f"{entry['prefix']}{entry['display_name']}",
                "plugin_name": "",
                "flags": "",
                "desc": entry["extra_info"],
                "music": "",
                "li": "div"
            }
            npcdata = util.render_template("templates/npc/npc_preview.html", context)
            bettingdata += f"<tr><td>{entry["delay"]}</td><td>{entry["count"]}</td><td>{npcdata}</td></tr>"
    bettingdata += "</table>"

    n = name.split("/")[-1].replace(".cfg","")
    util.write(f"{util.out_dir()}/wavesets/{n}.json",json.dumps(output,indent=2))
    html_mapsets += f"<li><a href=\"{n}{util.FILEEND}\">{n}</a></li>"

    mm = util.music_modal(data["Betting"]["BetWars"]["music_background"])
    assert mm is not None
    MUSIC_BY_TITLE[mm["musictitle"]]=mm
    betting_music = util.musicmodal_to_html(mm)
    desc = f'<div style="margin-bottom: 1em;margin-top:1em;">{util.ui("BETTING_DESC")}</div>'
    context = {
        "wavesetlistdata": betting_music + desc + bettingdata,
    }
    return util.render_template("templates/betting/bettingdata.html", context), html_mapsets


#### ZR: Rogue ####
def parse_rogue(name: str, data: dict[str, Any], html_mapsets: str) -> tuple[str, str]:
    data=data["Rogue"]
    wd = defaultdict(str,data)
    info_html: str = ""

    info_html += f"<h2>{util.ui('STARTING_ARTIFACTS')}</h2>\n"
    for artifact in data["Setup"]["Starting"].keys():
        info_html += rogue_item_modal(artifact)

    # All Artifacts
    rogue_num = int(data["Rogue"]["roguestyle"])+1
    rogue_key = f"Rogue {rogue_num}"
    rogue_label = f"{util.ui('NAV_ROGUE').replace('ZR: ', '')} {rogue_num}" if util.CURRENT_LANG != "en" else rogue_key
    info_html += f"<h2>{util.ui('ARTIFACTS')}</h2>\n"
    for artifact, a_data in data["Rogue"]["Artifacts"].items():
        if defaultdict(str, a_data)["hidden"]=="1":
            continue
        info_html += rogue_item_modal(artifact,a_data)
        add_artifact(artifact, a_data, rogue_key, rogue_label)

    # Curses
    info_html += f"<h2>{util.ui('CURSES')}</h2>\n"
    for curse in data["Rogue"]["Curses"].keys():
        info_html += rogue_item_modal(curse)

    # Floors
    info_html += f"<h2>{util.ui('FLOORS')}</h2>\n"
    for idx, (floor_name, floor_data) in enumerate(data["Rogue"]["Floors"].items()):
        rooms = floor_data["rooms"]
        dd = defaultdict(str, floor_data)
        display_floor = util.get_key(floor_name, silent=True)
        if "key" in floor_data:
            key_display = util.get_key(dd["key"], silent=True)
            key_ui = "ONLY_WITHOUT_KEY" if dd["keyinverse"]=="1" else "ONLY_WITH_KEY"
            key_text = f"<div>{util.ui(key_ui, key=key_display)}</div>\n"
        else:
            key_text = ""
        rooms_ui = "ROOMS_PLURAL" if int(rooms) > 1 else "ROOMS_SINGLE"
        info_html += f"<h3>{idx+1}. {display_floor}</h3>\n{key_text}<div>{util.ui(rooms_ui, rooms=rooms)}</div>\n"

        for entry, val in floor_data.items():
            if "music" in entry:
                modal = util.music_modal(val)
                assert modal is not None
                MUSIC_BY_TITLE[modal["musictitle"]] = modal
                info_html += f"{entry.split("_")[0].title()}: {util.musicmodal_to_html(modal)}"

        info_html += "<ul>\n"
        for sname, sdata in floor_data["Stages"].items():
            info_html = parse_rogue_stage(info_html,sname,sdata,name,floor_name,display_floor,rogue_num,rogue_label)
        info_html += f"</ul>\n<h4>{util.ui('FINAL')}</h4>\n<ul>\n"
        for sname, sdata in floor_data["Final"].items():
            info_html = parse_rogue_stage(info_html,sname,sdata,name,floor_name,display_floor,rogue_num,rogue_label)
        info_html += "</ul>\n"

    # List in rogue.html
    n = name.split("/")[-1].replace(".cfg","")
    html_link = f"<li><a href=\"{n}{util.FILEEND}\">{n} - {rogue_label}</a></li>"
    if rogue_num == 1:
        html_mapsets = html_link + html_mapsets
    else:
        html_mapsets += html_link


    context = { # startcash, wavesetlistdata
        "startcash": wd["Setup"]["cash"],
        "wavesetlistname": rogue_label,
        "wavesetlistdata": info_html,
        "character_hired_by": f"{util.apply_morecolors(DEFAULT_MISSION_CLIENT) if rogue_num == 1 else util.apply_morecolors("{black}Izan")}"
    }
    HTML_WAVESET_LIST = util.render_template("templates/rogue/roguedata.html", context)
    return HTML_WAVESET_LIST, html_mapsets

def rogue_item_modal(name: str, obj: dict[str, str] | str | None = None):
    desc = util.divfornewline(util.apply_morecolors(util.get_key(f"{name} Desc")))
    if type(obj) is str: # keyonwin in const
        desc += f"\n<div>{util.get_key(obj, silent=True)}</div>\n"
    elif obj is None:
        obj = {}
    context = {
        "shopcost": f"△ {obj["shopcost"]}" if "shopcost" in obj else "",
        "dropchance": util.ui("DROPCHANCE", chance=obj["dropchance"]) if "dropchance" in obj else "",
        "name": util.get_key(name),
        "desc": desc
    }
    return util.render_template("templates/rogue/rogue_item.html", context)

def add_artifact(name: str, obj: dict[str,str], a_from_key: str, a_from_display: str):
    a_id = util.id_from_str(name)
    if a_id in ARTIFACTS:
        if a_from_key not in ARTIFACTS[a_id]["from_key"].split(", "):
            ARTIFACTS[a_id]["from"] += f", {a_from_display}"
            ARTIFACTS[a_id]["from_key"] += f", {a_from_key}"
    else:
        ARTIFACTS[a_id] = obj | {
            "name": util.get_key(name),
            "raw_name": util.get_key(name, lang="en"),
            "description": util.get_key(f"{name} Desc"),
            "from": a_from_display,
            "from_key": a_from_key,
            "id": a_id
        }

def parse_rogue_stage(info_html: str, snameraw: str, sdata: dict[str, Any], name: str, floor_name_raw: str, floor_name_display: str, rogue_num: int, rogue_label: str) -> str:
    sdesc=util.get_key(snameraw + " Desc",empty_on_fail=True,silent=True)
    if len(sdesc)>0:
        sdesc=f"<div>{sdesc}</div>"
    sname=util.get_key(snameraw)
    sd = defaultdict(str, sdata)
    util.log(f"    {snameraw}{" "*(max(1, 35-len(snameraw)))}| {sd["wave"] if "wave" in sdata else "-"}")
    if "key" in sdata:
        key_display = util.get_key(sd["key"], silent=True)
        key_ui = "ONLY_WITHOUT_KEY" if sd["keyinverse"]=="1" else "ONLY_WITH_KEY"
        key_text = f"<div>{util.ui(key_ui, key=key_display)}</div>\n"
    else:
        key_text = ""
    enc_func = sd["func_start"].strip()
    enc_id = modules.encounters.ENCOUNTER_ID_MAP.get((f"Rogue {rogue_num}", enc_func)) if enc_func else None

    if "wave" in sdata:
        # waveset viewer link
        wave_cfg = util.read(f"./TF2-Zombie-Riot/addons/sourcemod/configs/zombie_riot/{sdata["wave"]}.cfg")
        wave_cfg = unique_enemy_delays(wave_cfg)
        WAVESET_DATA: dict[str,Any] = vdf.loads(wave_cfg)["Waves"]
        absl = util.rogue_stage_link(name,floor_name_raw,snameraw)
        fullname = f"{rogue_label} - {floor_name_display} - {sname}"
        output = parse_waveset(sdata["wave"], WAVESET_DATA, absl, fullname, "")
        output["name"]=fullname
        util.write(f"{util.out_dir()}/wavesets/{absl}.json",json.dumps(output,indent=2))
        enc_suffix = f' <a class="secondary" href="encounters{util.FILEEND}?id={enc_id}">[{util.ui("ENC_VIEW_ENCOUNTER")}]</a>' if enc_id else ""
        context = {
            "name": f'<a href="waveset_viewer{util.FILEEND}?w={absl}">{sname}</a>{enc_suffix}',
            "desc": f'{key_text}\n{sdesc}'
        }
    elif enc_id:
        context = {
            "name": f'<a href="encounters{util.FILEEND}?id={enc_id}">{sname}</a>',
            "desc": f'{key_text}\n{sdesc}'
        }
    else:
        # tool tip with info
        context = {
            "name": sname,
            "desc": f'{key_text}\n{sdesc}'
        }

    if len(context["desc"])>1:
        info_html += util.render_template("templates/rogue/rogue_encounter.html", context)
    else:
        info_html += util.render_template("templates/rogue/rogue_encounter_nodesc.html", context)

    return info_html

### ZR: Construction ###
def parse_const(name: str, data: dict[str, Any], html_mapsets: str) -> tuple[str, str]:
    data=data["Construction"]
    if "dungeon" in data["Setup"]: # Const 2
        return parse_const2(name,data,html_mapsets)
    elif "construction" in data["Setup"]: # Const 1
        return parse_const1(name,data,html_mapsets)
    raise NotImplementedError

def parse_const_stage(info_html: str, cfgfile: str, keyonwin: str, attacknum: str, constnum: int, const_label: str) -> str:
    util.log(f"    Attack {attacknum}{" "*(max(1, 35-len(f"Attack {attacknum}")))}| {cfgfile}")

    key_text = f"<div>{util.ui('KEY_ON_WIN', key=util.get_key(keyonwin, silent=True))}</div>\n" if keyonwin!="" else ""

    # waveset viewer link
    wave_cfg = util.read(f"./TF2-Zombie-Riot/addons/sourcemod/configs/zombie_riot/{cfgfile}.cfg")
    wave_cfg = unique_enemy_delays(wave_cfg)
    WAVESET_DATA: dict[str,Any] = vdf.loads(wave_cfg)["Waves"]
    absl = util.absolute_link(f"const{constnum}",attacknum+cfgfile)
    stage_short = cfgfile.replace("construction/","").replace("construction_rift/","")
    fullname = f"{const_label} - {util.ui('ATTACK_NUM', num=stage_short)}"
    output = parse_waveset(cfgfile, WAVESET_DATA, absl, fullname, "")
    output["name"]=fullname
    util.write(f"{util.out_dir()}/wavesets/{absl}.json",json.dumps(output,indent=2))
    context = {
        "name": f'<a href="waveset_viewer{util.FILEEND}?w={absl}">{stage_short}</a>',
        "desc": f'{key_text}'
    }

    info_html += util.render_template(f"templates/rogue/rogue_encounter{"_nodesc"*int(len(key_text)==0)}.html", context)

    return info_html

def parse_random_music(obj: dict[str, Any]):
    out = ""

    # Base music [1]
    modal = util.music_modal(obj)
    assert modal is not None
    MUSIC_BY_TITLE[modal["musictitle"]] = modal
    out += util.musicmodal_to_html(modal)

    if "interactive" in obj:
        for file, case in obj["interactive"].items():
            objc=obj.copy()
            objc["file"] = file
            modal = util.music_modal(objc)
            assert modal is not None
            out += f'<div style="margin:1em;"><span class="secondary">{case.split("_")[1]}:</span> {util.musicmodal_to_html(modal)}</div>'

    return out


### CONST 1 ###
def parse_const1(name: str, data: dict[str, Any], html_mapsets: str) -> tuple[str, str]:
    info_html = ""
    const_key = "Construction 1"
    const_label = f"{util.ui('NAV_CONSTRUCTION').replace('ZR: ', '')} 1" if util.CURRENT_LANG != "en" else const_key

    # Starting Artifacts
    info_html += f"<h2>{util.ui('STARTING_ARTIFACTS')}</h2>\n"
    for artifact in data["Setup"]["Starting"].keys():
        info_html += rogue_item_modal(artifact)

    # All Artifacts
    info_html += f"<h2>{util.ui('ARTIFACTS')}</h2>\n"
    info_html += "<ul>\n"
    for artifact, a_data in data["Construction"]["Artifacts"].items():
        if defaultdict(str, a_data)["hidden"]=="1":
            continue
        info_html += rogue_item_modal(artifact,a_data)
        add_artifact(artifact, a_data, const_key, const_label)
    info_html += "</ul>\n"

    # All Research
    info_html += f"<h2>{util.ui('RESEARCH')}</h2>\n"
    info_html += "<ul>\n"
    for research in data["Construction"]["Research"]:
        if defaultdict(str, data["Construction"]["Research"][research])["hidden"]=="1":
            continue
        info_html += parse_const_research(research,data["Construction"]["Research"][research])
    info_html += "</ul>\n"

    # All Resources
    info_html += f"<h2>{util.ui('RESOURCES')}</h2>\n<div>{util.ui('MAX_RESOURCES', count=data['Construction']['resourcecount'])}</div>"
    info_html += "<ul>\n"
    for resource in data["Construction"]["Resources"]:
        info_html += parse_const_resource(resource,data["Construction"]["Resources"][resource])
    info_html += "</ul>\n"

    # Random music
    info_html += f"<h2>{util.ui('MUSIC_HEADING')}</h2>\n<div>{util.ui('MUSIC_INTERACTIVE_NOTE')}</div>\n"
    info_html += "<ul>\n"
    for music in data["Construction"]["RandomMusic"]:
        info_html += parse_random_music(data["Construction"]["RandomMusic"][music])
    info_html += "</ul>\n"

    # Attacks
    info_html += f"<h2>{util.ui('ATTACKS')}</h2>\n"
    attacknum = "?"
    for attacknum, waves in data["Construction"]["Attacks"].items():
        info_html += f"<h3>{util.ui('ATTACK_NUM', num=attacknum)}</h3>\n"

        info_html += "<ul>\n"
        for file,keyonwin in waves.items():
            info_html = parse_const_stage(info_html,file,keyonwin,attacknum,1,const_label)
        info_html += "</ul>\n"

    info_html += f"<h2>{util.ui('FINAL_ATTACK')}</h2>\n"
    info_html += "<ul>\n"
    for file, keyonwin in data["Construction"]["FinalAttack"].items():
        info_html = parse_const_stage(info_html, file, keyonwin, attacknum, 1, const_label)
    info_html += "</ul>\n"

    # List in construction.html
    n = name.split("/")[-1].replace(".cfg","")
    html_link = f"<li><a href=\"{n}{util.FILEEND}\">{n} - {const_label}</a></li>"
    if "zr_const2_headquarters" not in html_mapsets:
        html_mapsets += html_link
    else:
        html_mapsets = html_link + html_mapsets


    wd = defaultdict(str,data)
    context = { # startcash, wavesetlistdata
        "startcash": wd["Setup"]["cash"],
        "wavesetlistname": const_label,
        "wavesetlistdata": info_html,
        "character_hired_by": util.apply_morecolors(DEFAULT_MISSION_CLIENT)
    }
    HTML_WAVESET_LIST = util.render_template("templates/rogue/roguedata.html", context)
    return HTML_WAVESET_LIST, html_mapsets

def parse_const_research(name: str, obj: dict[str, Any]):
    dd=defaultdict(str,obj)
    key_text = f"<div>{util.ui('REQUIRED_RESEARCH', key=util.get_key(dd['key'], silent=True))}</div>\n" if dd["key"]!="" else ""
    fulldesc = key_text + util.get_key(f"{name} Desc")

    cost_text = ""
    for item,amt in obj["cost"].items():
        mat_name = util.get_key(item.title(), silent=True)
        cost_text += f"<div>{amt} {util.html_img(modules.shared.get_npc_icon(f"material_{item}"))} {mat_name}</div>"
    context = {
        "cost": cost_text,
        "name": util.get_key(name),
        "desc": util.divfornewline(util.apply_morecolors(fulldesc))
    }
    return util.render_template("templates/const/const_item.html", context)

def parse_const_resource(name: str, obj: dict[str, str]):
    npcinfo = NPCS_BY_FILENAME[name]
    raw_res_name = npcinfo.raw_name or npcinfo.name
    context = {
        "name": util.html_img(modules.shared.get_npc_icon(npcinfo.icon)) + util.get_key(raw_res_name),
        "cost": "",
        "desc": f"""<div>{util.ui('RES_MIN_DIST', dist=obj["distance"])}</div>
                <div>{util.ui('RES_RATE', rate=obj["common"])}</div>
                <div>{util.ui('RES_HEALTH', hp=obj["health"])}</div>
                <div>{util.ui('RES_MIN_DMG', dmg=obj["defense"])}</div>
                """
    }
    return util.render_template("templates/const/const_item.html", context)


### CONST 2 ###
def parse_const2(name: str, data: dict[str, Any], html_mapsets: str) -> tuple[str, str]:
    info_html = ""
    const_key = "Construction 2"
    const_label = f"{util.ui('NAV_CONSTRUCTION').replace('ZR: ', '')} 2" if util.CURRENT_LANG != "en" else const_key

    # Starting Artifacts
    info_html += f"<h2>{util.ui('STARTING_ARTIFACTS')}</h2>\n"
    for artifact,keyonwin in data["Setup"]["Starting"].items():
        info_html += rogue_item_modal(artifact,keyonwin)

    # All Artifacts
    info_html += f"<h2>{util.ui('ARTIFACTS')}</h2>\n"
    info_html += "<ul>\n"
    for artifact, a_data in data["Dungeon"]["Artifacts"].items():
        if defaultdict(str, a_data)["hidden"]=="1":
            continue
        info_html += rogue_item_modal(artifact,a_data)
        add_artifact(artifact, a_data, const_key, const_label)
    info_html += "</ul>\n"

    # Random music
    info_html += f"<h2>{util.ui('MUSIC_HEADING')}</h2>\n"
    info_html += "<ul>\n"
    # Setup Music
    modal = util.music_modal(data["Dungeon"]["music_setup"])
    assert modal is not None
    MUSIC_BY_TITLE[modal["musictitle"]] = modal
    info_html += f"Setup: {util.musicmodal_to_html(modal)}"
    for music in data["Dungeon"]["RandomMusic"]:
        info_html += parse_random_music(data["Dungeon"]["RandomMusic"][music])
    info_html += "</ul>\n"

    # Raids
    info_html += f"<h2>{util.ui('RAIDS')}</h2>\n"
    for attacknum, waves in data["Dungeon"]["Raids"].items():
        try:
            int(attacknum)
        except ValueError:
            continue

        info_html += f"<h3>{util.ui('ATTACK_NUM', num=attacknum)}</h3>\n"

        info_html += "<ul>\n"
        for file,keyonwin in waves.items():
            info_html = parse_const_stage(info_html,file,keyonwin,attacknum,2,const_label)
        info_html += "</ul>\n"

    # Dungeon Encounters
    dungeon_rooms = data["Dungeon"].get("Rooms", {})
    enc_items_html = ""
    for room_raw, rdata in dungeon_rooms.items():
        if not isinstance(rdata, dict):
            continue
        efunc = rdata.get("func_start", "").strip()
        eid = modules.encounters.ENCOUNTER_ID_MAP.get((const_key, efunc)) if efunc else None
        if eid:
            rname = util.get_key(room_raw, silent=True)
            rdesc = util.get_key(f"{room_raw} Desc", empty_on_fail=True, silent=True)
            rkey = rdata.get("key", "").strip()
            key_text = f"<div>{util.ui('ONLY_WITH_KEY', key=util.get_key(rkey, silent=True))}</div>\n" if rkey else ""
            desc_html = f"{key_text}<div>{rdesc}</div>" if rdesc else key_text
            ctx = {"name": f'<a href="encounters{util.FILEEND}?id={eid}">{rname}</a>', "desc": desc_html}
            tpl = "templates/rogue/rogue_encounter.html" if len(desc_html) > 1 else "templates/rogue/rogue_encounter_nodesc.html"
            enc_items_html += util.render_template(tpl, ctx)
    if enc_items_html:
        info_html += f"<h2>{util.ui('NAV_ENCOUNTERS')}</h2>\n<ul>\n{enc_items_html}</ul>\n"

    # List in construction.html
    n = name.split("/")[-1].replace(".cfg","")
    html_link = f"<li><a href=\"{n}{util.FILEEND}\">{n} - {const_label}</a></li>"
    if "zr_construction" in html_mapsets:
        html_mapsets += html_link
    else:
        html_mapsets = html_link + html_mapsets

    wd = defaultdict(str,data)
    context = {
        "startcash": wd["Setup"]["cash"],
        "wavesetlistname": const_label,
        "wavesetlistdata": info_html,
        "character_hired_by": util.apply_morecolors("{white}Bob the First") # Hardcoding :D
    }
    HTML_WAVESET_LIST = util.render_template("templates/rogue/roguedata.html", context)

    return HTML_WAVESET_LIST,html_mapsets


def build():
    global waveset_cache, NPCS_BY_FILENAME, NPCS_BY_CATEGORY
    global DEFAULT_CASH_BY_WAVE, DEFAULT_MISSION_CLIENT
    global MUSIC_BY_TITLE, ARTIFACTS, COMPLETE_ITEM_MAP

    out = util.out_dir()
    waveset_cache = {}
    MUSIC_BY_TITLE = {}
    ARTIFACTS = {}
    COMPLETE_ITEM_MAP = {}

    util.log(f"[{util.CURRENT_LANG}] Fetching base data...")
    NPCS_BY_FILENAME, NPCS_BY_CATEGORY = parse_all_npcs()
    if not DEFAULT_CASH_BY_WAVE:
        DEFAULT_CASH_BY_WAVE = parse_default_cash()
    if not DEFAULT_MISSION_CLIENT:
        DEFAULT_MISSION_CLIENT = parse_default_mission_client()

    cfg_files: dict[str, tuple[str | None, str | None]] = {
        "classic.cfg": (f"{out}/survival.html", util.ui("NAV_SURVIVAL").replace("ZR: ", "")),
        "fastmode.cfg": (f"{out}/raidrush.html", util.ui("NAV_RAIDRUSH").replace("ZR: ", "")),
    }
    for file in sorted(os.listdir("./TF2-Zombie-Riot/addons/sourcemod/configs/zombie_riot/maps/")):
        if ".cfg" in file:
            cfg_files[f"maps/{file}"] = (None, None)

    html_specialmaps = ""
    html_otherset: dict[str, str] = {}
    for f, (target_html, title_override) in cfg_files.items():
        html_specialmaps, html_otherset = parse_waveset_list_cfg(
            f, html_specialmaps, html_otherset, filename_md=target_html, display_title=title_override
        )

    util.write(f"{out}/data/npcs_by_category.json", json.dumps(NPCS_BY_CATEGORY,indent=2))
    util.write(f"{out}/data/music_by_title.json", json.dumps(MUSIC_BY_TITLE,indent=2))
    util.write(f"{out}/data/artifacts.json", json.dumps(list(ARTIFACTS.values()),indent=2))
    util.write(f"{out}/data/complete_item_map.json", json.dumps(COMPLETE_ITEM_MAP,indent=2))

    # Get current commit SHA for TF2-Zombie-Riot
    COMMIT_SHA = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd="TF2-Zombie-Riot").strip().decode("utf-8")
    COMMIT_SHA_SHORT = subprocess.check_output(["git", "rev-parse", "--short", "HEAD"], cwd="TF2-Zombie-Riot").strip().decode("utf-8")

    context = {
        "wavesetlistdata": html_specialmaps,
        "wavesetlistname": util.ui("SPECIAL_MAPS_TITLE")
    }
    util.write(f"{out}/special.html", util.render_template("templates/waveset/mapset_list.html", context))

    otherset_titles = {
        "Rogue": util.ui("NAV_ROGUE").replace("ZR: ", ""),
        "Construction": util.ui("NAV_CONSTRUCTION").replace("ZR: ", ""),
    }
    for name, html in html_otherset.items():
        context = {
            "wavesetlistdata": html,
            "wavesetlistname": otherset_titles.get(name, name)
        }
        util.write(f"{out}/{name.lower()}.html", util.render_template("templates/waveset/mapset_list.html", context))

    parsed_time_str = util.ui(
        "PARSE_RUN_TIME",
        time=datetime.now().strftime('%H:%M:%S %d.%m.%Y'),
        tz=time.tzname[time.daylight]
    )
    commit_label = util.ui("PARSE_RUN_COMMIT")
    context = {
        "parse_run": f"{parsed_time_str}</sub><br><sub>{commit_label} <a href=\"https://github.com/foolishservers/TF2-Zombie-Riot/commit/{COMMIT_SHA}\">foolishservers/TF2-Zombie-Riot@{COMMIT_SHA_SHORT}</a><br>",
    }
    util.write(f"{out}/index.html", util.render_template("templates/index.html", context))
