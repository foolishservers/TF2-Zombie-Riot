# Discord component embed generation for items on the wiki
# https://docs.discord.com/developers/link-previews/component-embeds
# This is written as a separate module to keep the code clean.

import util
import json
import re
from typing import Any

SW_ID_ALPHABET = "abcdefghijklmnopqrstuvwxyz"

def _swid_token(idx: int) -> str:
    return SW_ID_ALPHABET[idx] if idx < len(SW_ID_ALPHABET) else f"_{idx}_"

def _safe_int(val: Any) -> int:
    try:
        return int(val)
    except (ValueError, TypeError):
        return 0

# see file://./../docs/static/js/items.js impl
def modwep_item_block(block_item_list: list[dict[str, Any]], parent_data: dict[str, Any]) -> list[dict[str, Any]]:
    for category, data in parent_data.items():
        if not category.startswith("$") and isinstance(data, dict):
            block_item_list = modwep_item_block(block_item_list, data)

        if category == "$items":
            for item in data:
                if "subweapons" in item: # Trophies have no subweapons key
                    if isinstance(item["subweapons"], dict) and "items" in item["subweapons"]:
                        block_item_list.extend(
                            modwep_swexplore(
                                item["subweapons"]["items"],
                                f"{item['wid']}+a",
                                [],
                                _safe_int(item.get("rawcost", 0)),
                                item["type"] == "weaponkit",
                            )
                        )
                    del item["subweapons"]
                item["embed_path"] = item["wid"]
                block_item_list.append(item)

    return block_item_list

def modwep_swexplore(
    item_data: list[dict[str, Any]],
    swpath: str,
    sw_flat: list[dict[str, Any]],
    cumulative_cost: int,
    iskit: bool,
) -> list[dict[str, Any]]: # flattens subweapon list
    for idx, subwep in enumerate(item_data):
        new_path = swpath + _swid_token(idx)
        new_cumulative_cost = cumulative_cost + _safe_int(subwep.get("rawcost", 0))
        if isinstance(subwep.get("subweapons"), dict) and "items" in subwep["subweapons"]:
            sw_flat = modwep_swexplore(subwep["subweapons"]["items"], new_path, sw_flat, new_cumulative_cost, iskit)
        if "subweapons" in subwep:
            del subwep["subweapons"]
        subwep["embed_path"] = new_path
        subwep["cost_total"] = cumulative_cost # will be shown as: Additional enhancement path cost:
        if iskit:
            subwep["type"] += "_sub"
        sw_flat.append(subwep)
    return sw_flat

TYPEMAP_BY_LANG: dict[str, dict[str, str]] = {
    "en": {
        "weapon": "Weapon",
        "weaponkit": "Weapon Kit",
        "weapon_sub": "Weapon Kit Item",
        "weaponpap": "Weapon Enhancement",
        "weaponpap_sub": "Weapon Kit Enhancement",
        "upgrade": "Upgrade",
        "perk": "Level Perk",
        "barrack": "Barrack",
        "trophy": "Trophy",
        "inventory": "Inventory",
    },
    "ko": {
        "weapon": "무기",
        "weaponkit": "무기 키트",
        "weapon_sub": "무기 키트 아이템",
        "weaponpap": "무기 강화",
        "weaponpap_sub": "무기 키트 강화",
        "upgrade": "업그레이드",
        "perk": "레벨 특전",
        "barrack": "배럭",
        "trophy": "트로피",
        "inventory": "인벤토리",
    },
}

LABELS_BY_LANG: dict[str, dict[str, str]] = {
    "en": {
        "embed_header": "✧ TF2 Zombie Riot Wiki",
        "items_section": "Items",
        "level": "Level",
        "enh_path": "Enhancement Path",
        "faction": "Faction",
        "archetype": "Archetype",
        "item": "Item",
        "weapon_kit": "Weapon Kit",
        "base_weapon": "Base Weapon",
        "obtained_by": "Obtained by ||{obtain_str}||",
        "obtain_3": "beating {npc} in the waveset [{waveset}]({url}). *[{mode}]*",
        "obtain_2": "beating the waveset [{waveset}]({url}). *[{mode}]*",
        "obtain_1": "beating {name}.",
    },
    "ko": {
        "embed_header": "✧ TF2 좀비 라이엇 위키",
        "items_section": "아이템",
        "level": "레벨",
        "enh_path": "강화 경로",
        "faction": "진영",
        "archetype": "역할군",
        "item": "아이템",
        "weapon_kit": "무기 키트",
        "base_weapon": "기본 무기",
        "obtained_by": "획득 방법: ||{obtain_str}||",
        "obtain_3": "[{waveset}]({url}) 웨이브셋에서 {npc} 처치 *[{mode}]*",
        "obtain_2": "[{waveset}]({url}) 웨이브셋 클리어 *[{mode}]*",
        "obtain_1": "{name} 클리어",
    },
}

def build():
    out = util.out_dir()
    lang = util.CURRENT_LANG
    util.log(f"[{lang}] Generating item embeds...")

    items_data = json.loads(util.read(f"{out}/data/items.json"))
    item_list = modwep_item_block([], items_data)
    del items_data

    hostname = util.HOSTNAME.rstrip("/") + "/"
    lang_prefix = "" if lang == "en" else f"{lang}/"
    typemap = TYPEMAP_BY_LANG.get(lang, TYPEMAP_BY_LANG["en"])
    labels = LABELS_BY_LANG.get(lang, LABELS_BY_LANG["en"])
    template = util.read("templates/embed/item.html")

    for item in item_list:
        filename = item["embed_path"] + ".html"

        embed_parts = item["embed_path"].split("+")
        item_url = f"{lang_prefix}items{util.FILEEND}?wid={embed_parts[0]}"
        if len(embed_parts) > 1:
            item_url += f"&swid={embed_parts[1]}"

        # General weapon info
        tags_list = item.get("tags", [])
        tags = f"\n*{' '.join([f'#{tag}' for tag in tags_list])}*" if tags_list else ""

        author = ""
        if "author" in item and item["author"]:
            author = f"\n*{util.remove_morecolors(item['author'])}*"

        extra_info = ""
        if "lvl" in item and item["lvl"]:
            extra_info += f"{labels['level']} {item['lvl']} | "
        if "cost" in item and item["cost"]:
            extra_info += f"{item['cost']} | "
        if "cost_total" in item:
            extra_info += f"{labels['enh_path']}: ${item['cost_total']} | "
        if "faction" in item and item["faction"]:
            extra_info += f"{labels['faction']}: {item['faction']} | "
        if "archetype" in item and item["archetype"]:
            extra_info += f"{labels['archetype']}: {item['archetype']} | "
        extra_info = extra_info.strip(" |")

        desc_md = util.remove_morecolors(
            re.sub(r"(?m)^(\s*)-(?=[^\d\s-])", r"\1- ", item.get("description", ""))
        ) # "-Does thing" -> "- Does thing"

        item_actions: list[dict[str, Any]] = []
        if item["type"] == "weapon_sub" or item["type"] == "weaponpap_sub":
            item_actions.append(util.embed_url(item_url.split("&")[0], labels["weapon_kit"], hostname=hostname))
        if item["type"] == "weaponpap":
            item_actions.append(util.embed_url(item_url.split("&")[0], labels["base_weapon"], hostname=hostname))

        # Trophy / item obtain info
        obtain_components: list[dict[str, Any]] = []
        if "to_obtain" in item and item["to_obtain"]:
            obtain_parts = item["to_obtain"]["name"].split("|")
            waveset_url = f"{hostname}{lang_prefix}waveset_viewer{util.FILEEND}?w={item['to_obtain']['file']}"
            if len(obtain_parts) == 3:
                obtain_str = labels["obtain_3"].format(
                    mode=obtain_parts[0],
                    waveset=obtain_parts[1],
                    npc=obtain_parts[2],
                    url=waveset_url,
                )
            elif len(obtain_parts) == 2:
                obtain_str = labels["obtain_2"].format(
                    mode=obtain_parts[0],
                    waveset=obtain_parts[1],
                    url=waveset_url,
                )
            elif len(obtain_parts) == 1:
                obtain_str = labels["obtain_1"].format(name=obtain_parts[0])
            else:
                print(item["to_obtain"]["name"])
                raise NotImplementedError("obtain_parts should always be of length 1-3")

            obtain_components.append({"type": 14})
            obtain_components.append({
                "type": 10,
                "content": labels["obtained_by"].format(obtain_str=obtain_str),
            })

        if ("icon" not in item) or (not item["icon"]):
            match item["type"]:
                case "trophy":
                    icon_path = "static/img/award.png"
                case "barrack":
                    icon_path = "static/img/users.png"
                case "perk":
                    icon_path = "static/img/arrow-up-circle.png"
                case "upgrade":
                    icon_path = "static/img/chevrons-up.png"
                case _:
                    icon_path = "static/img/missing_item.png"
        else:
            icon_path = item["icon"].removeprefix("../")

        type_label = typemap.get(item["type"], item["type"])
        component: dict[str, Any] = {
            "component": {
                "type": 17,
                "accent_color": int("CCC8C1", 16), # website accent color
                "components": [
                    {
                        "type": 9,
                        "components": [
                            {
                                "type": 10,
                                "content": f"-# {labels['embed_header']} - {labels['items_section']}",
                            },
                            {
                                "type": 10,
                                "content": f"# [{item['name']}]({hostname}{item_url}){tags}{author}",
                            },
                        ],
                        "accessory": {
                            "type": 11,
                            "media": {"url": f"{hostname}{icon_path}"},
                        },
                    },
                    {
                        "type": 10,
                        "content": f"*{type_label}*{' | ' if extra_info else ''}{extra_info}\n{desc_md}",
                    },
                    *obtain_components,
                ],
            }
        }

        if item_actions:
            component["component"]["components"] += [
                {"type": 14}, # divider
                {
                    "type": 1,
                    "components": [util.embed_url(item_url, labels["item"], hostname=hostname)] + item_actions,
                },
            ]
        context = {
            "WEAPON_NAME": item["name"],
            "METADATA": json.dumps(component, ensure_ascii=False),
            "SRCURL": f"{hostname}{item_url}",
        }
        util.write(f"{out}/embed/{filename}", util.fill_template(template, context))
