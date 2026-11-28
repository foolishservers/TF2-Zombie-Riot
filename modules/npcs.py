import util
import json
import modules.shared

def map_flags(flags: list[str]) -> str:
    labels = [
        lbl
        for flag in flags
        if flag != "0" and flag != "-1" and (lbl := modules.shared.get_flag_label(flag))
    ]
    return ", ".join(labels)

def category_display_name(category: str) -> str:
    """
    Translate an NPC category (e.g. "Type_Expidonsa") via config/ui.yml key "NPC_CAT_<Name>".
    Falls back to the English entry, then to the auto-generated English name.
    """
    base = category.split("|")[0].replace("Type_", "")
    if base == "-1":
        base = "Unknown"
    english_fallback = category.replace("Type_","").replace("-1","Unknown").title()
    ui_key = f"NPC_CAT_{base}"
    if ui_key in util.UI_PHRASES:
        return util.ui(ui_key)
    return english_fallback

def build():
    out = util.out_dir()
    util.log(f"[{util.CURRENT_LANG}] Parsing NPCs into an encyclopedia...")
    NPCS_BY_CATEGORY = json.loads(util.read(f"{out}/data/npcs_by_category.json"))
    npc_list_html = ""
    for category, npc_list in sorted(NPCS_BY_CATEGORY.items()):
        category_name = category_display_name(category)
        if category != "Type_Hidden":
            npc_list_html += util.render_template("templates/npc/category_block_start.html", {"key": category_name})
            if category == "Type_Raid":
                npc_list_html += f'<div style="margin-bottom:1em;">{util.ui("NPC_RAID_NOTE")}</div>\n'
            for npc in sorted(npc_list, key=lambda npc: npc["name"]):
                context = {}
                music = ""
                for entry in npc["music_entries"]:
                    music += util.musicmodal_to_html(entry)

                context["npc_icon"] = util.html_img(modules.shared.get_npc_icon(npc["icon"]))
                context["npc_name"] = npc["name"]
                context["plugin_name"] = npc["plugin"]
                context["flags"] = map_flags(npc["flags"])
                context["desc"] = f"{npc["description"].replace("\n","<br>")}"
                context["music"] = music

                npc_list_html += util.render_template("templates/npc/npc_preview.html", context)

            npc_list_html += "</details>\n"

    context = {
        "npcdata": npc_list_html
    }
    util.write(f"{out}/npcs.html", util.render_template("templates/npc/npcs.html", context))
