import glob
import json
import os
import re
from collections import defaultdict
from typing import Any

import vdf
import util


ROGUELIKE_SP_GLOB = "./TF2-Zombie-Riot/addons/sourcemod/scripting/zombie_riot/roguelike/*.sp"
MAPS_DIR = "./TF2-Zombie-Riot/addons/sourcemod/configs/zombie_riot/maps"
APPEND_CONFIG_PATH = "./config/encounter_append.yml"

# Pure battle-modifier func_start functions that have no player vote/choices
NON_CHOICE_FUNCS = {
    "Rogue_Encounter_HardBattle",
    "Rogue_Encounter_BossBattle",
    "Rogue_Encounter_ForcedHunterBattle",
    "Rogue_Encounter_WarpedBattle",
    "Rogue_VoidOutbreak_Battle",
    "Rogue_Encounter_GamemodeMadnessBattle",
    "Rogue_Encounter_GamemodeMadnessBattle_SZF",
    "Rogue_Encounter_GamemodeMadnessBattle_Slender",
    "Rogue_Encounter_GamemodeMadnessBattle_ZombieRiot",
}

# Exported map from (source_key, func_name) -> encounter_id for wavesets.py linking
ENCOUNTER_ID_MAP: dict[tuple[str, str], str] = {}

_SP_FUNCS: dict[str, tuple[str, str, str]] = {}  # name -> (filename, params, body)
_SP_FILE_FUNCS: dict[tuple[str, str], tuple[str, str]] = {}  # (filename, name) -> (params, body)
_SP_DEFINES: dict[str, str] = {}
_SP_ARRAYS: dict[str, list[str]] = {}
_APPEND_TRANSLATIONS: dict[str, dict[str, str]] = {}


def _load_append_translations():
    _APPEND_TRANSLATIONS.clear()
    if not os.path.isfile(APPEND_CONFIG_PATH):
        return
    raw = util.load_yaml(APPEND_CONFIG_PATH) or {}
    if isinstance(raw, dict):
        for k, v in raw.items():
            if isinstance(v, dict):
                _APPEND_TRANSLATIONS[str(k)] = {str(lk): str(lv) for lk, lv in v.items() if lv is not None}


def _translate_append(raw_text: str, strip_parens: bool = False) -> str:
    """Translate a hardcoded vote.Append string via config/encounter_append.yml.
    If empty or missing for the current language, returns the original text unchanged.
    """
    stripped = raw_text.strip()
    inner = stripped[1:-1].strip() if (stripped.startswith("(") and stripped.endswith(")")) else stripped
    entry = _APPEND_TRANSLATIONS.get(inner) or _APPEND_TRANSLATIONS.get(stripped)
    if entry:
        translated = entry.get(util.CURRENT_LANG, "").strip()
        if translated:
            if strip_parens:
                return translated
            if stripped.startswith("(") and stripped.endswith(")"):
                lead = raw_text[: len(raw_text) - len(raw_text.lstrip())]
                return f"{lead}({translated})"
            lead = raw_text[: len(raw_text) - len(raw_text.lstrip())]
            return f"{lead}{translated}"
    return inner if strip_parens else raw_text


def _lookup_func(fn_name: str, prefer_file: str | None = None) -> tuple[str, str, str] | None:
    if prefer_file and (prefer_file, fn_name) in _SP_FILE_FUNCS:
        params, body = _SP_FILE_FUNCS[(prefer_file, fn_name)]
        return (prefer_file, params, body)
    return _SP_FUNCS.get(fn_name)


def _strip_comments(src: str) -> str:
    pattern = re.compile(r'"(?:\\.|[^"\\])*"|/\*[\s\S]*?\*/|//[^\n]*')
    return pattern.sub(lambda m: m.group(0) if m.group(0).startswith('"') else "", src)


def _find_matching_brace(src: str, open_idx: int) -> int:
    depth = 0
    in_str = False
    i = open_idx
    n = len(src)
    while i < n:
        ch = src[i]
        if in_str:
            if ch == "\\" and i + 1 < n:
                i += 2
                continue
            if ch == '"':
                in_str = False
        else:
            if ch == '"':
                in_str = True
            elif ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth == 0:
                    return i
        i += 1
    return n - 1


def _find_matching_paren(src: str, open_idx: int) -> int:
    depth = 0
    in_str = False
    i = open_idx
    n = len(src)
    while i < n:
        ch = src[i]
        if in_str:
            if ch == "\\" and i + 1 < n:
                i += 2
                continue
            if ch == '"':
                in_str = False
        else:
            if ch == '"':
                in_str = True
            elif ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
                if depth == 0:
                    return i
        i += 1
    return n - 1


def _load_sp_files():
    if _SP_FUNCS:
        return
    for path in sorted(glob.glob(ROGUELIKE_SP_GLOB)):
        with open(path, encoding="utf-8", errors="replace") as f:
            src = _strip_comments(f.read())
        fname = os.path.basename(path)

        for m in re.finditer(r'#define\s+([A-Za-z0-9_]+)\s+"([^"]+)"', src):
            _SP_DEFINES[m.group(1)] = m.group(2)

        for m in re.finditer(
            r'(?:static\s+)?(?:const\s+)?char\s+([A-Za-z0-9_]+)\s*\[\s*\]\s*\[\s*\]\s*=\s*\{',
            src,
        ):
            arr_name = m.group(1)
            end_idx = _find_matching_brace(src, m.end() - 1)
            arr_body = src[m.end():end_idx]
            items = re.findall(r'"([^"]+)"', arr_body)
            if items:
                _SP_ARRAYS[arr_name] = items

        for m in re.finditer(
            r'(?:^|\n)\s*((?:(?:public|static|stock)\s+)*)(?:float|void|Action|int|bool)\s+([A-Za-z0-9_]+)\s*\(([^)]*)\)\s*\{',
            src,
        ):
            qualifiers = m.group(1)
            fn_name = m.group(2)
            params = m.group(3).strip()
            brace_open = m.end() - 1
            brace_close = _find_matching_brace(src, brace_open)
            body = src[brace_open + 1:brace_close]
            _SP_FILE_FUNCS[(fname, fn_name)] = (params, body)
            if "static" not in qualifiers or fn_name not in _SP_FUNCS:
                _SP_FUNCS[fn_name] = (fname, params, body)


def _resolve_str_expr(expr: str, env: dict[str, str] | None = None) -> str | None:
    expr = expr.strip()
    if not expr:
        return None
    if expr.startswith('"') and expr.endswith('"'):
        return expr[1:-1]
    if expr in _SP_DEFINES:
        return _SP_DEFINES[expr]
    if env and expr in env:
        return env[expr]
    return None


def _split_top_level_args(arg_str: str) -> list[str]:
    args: list[str] = []
    cur: list[str] = []
    depth = 0
    in_str = False
    i = 0
    while i < len(arg_str):
        ch = arg_str[i]
        if in_str:
            cur.append(ch)
            if ch == "\\" and i + 1 < len(arg_str):
                i += 1
                cur.append(arg_str[i])
            elif ch == '"':
                in_str = False
        else:
            if ch == '"':
                in_str = True
                cur.append(ch)
            elif ch in "([{":
                depth += 1
                cur.append(ch)
            elif ch in ")]}":
                depth -= 1
                cur.append(ch)
            elif ch == "," and depth == 0:
                args.append("".join(cur).strip())
                cur = []
            else:
                cur.append(ch)
        i += 1
    tail = "".join(cur).strip()
    if tail:
        args.append(tail)
    return args


def _format_condition(cond_expr: str) -> str | None:
    c = re.sub(r"\s+", " ", cond_expr.strip())
    if not c:
        return None

    # Ignore internal/engine guard conditions
    if any(
        tok in c
        for tok in (
            "IsClientInGame",
            "IsValidEntity",
            "collection",
            "index !=",
            "index ==",
            "Rogue_GetRandomArtifact",
            "list.Length",
            "!list.Length",
            "found",
            "entity",
            "StrEqual(artifact.Name",
        )
    ):
        return None

    parts: list[str] = []

    # Rogue_HasNamedArtifact("X") / !Rogue_HasNamedArtifact("X")
    for m in re.finditer(r'(!?)\s*Rogue_HasNamedArtifact\s*\(\s*([^)]+)\s*\)', c):
        neg = bool(m.group(1))
        art_raw = _resolve_str_expr(m.group(2)) or m.group(2).strip().strip('"')
        art_disp = util.get_key(art_raw, silent=True)
        if neg:
            parts.append(util.ui("ENC_COND_NO_ARTIFACT", artifact=art_disp))
        else:
            parts.append(util.ui("ENC_COND_HAS_ARTIFACT", artifact=art_disp))

    # Items_HasNamedItem(client, "X")
    for m in re.finditer(r'Items_HasNamedItem\s*\([^,]+,\s*"([^"]+)"\s*\)', c):
        item_disp = util.get_key(m.group(1), silent=True)
        parts.append(util.ui("ENC_COND_HAS_ITEM", item=item_disp))

    # StrEqual(vote.Config, "X") (selected artifact/option in callback)
    for m in re.finditer(r'(?<!\!)\bStrEqual\s*\(\s*vote\d*\.Config\s*,\s*([^)]+)\s*\)', c):
        art_raw = _resolve_str_expr(m.group(1)) or m.group(1).strip().strip('"')
        art_disp = util.get_key(art_raw, silent=True)
        parts.append(util.ui("ENC_COND_SELECT_ARTIFACT", artifact=art_disp))

    # Rogue_GetChaosLevel() > / >= / < / <= / == N
    for m in re.finditer(r'Rogue_GetChaosLevel\s*\(\s*\)\s*(>=|<=|>|<|==|!=)\s*(\d+)', c):
        parts.append(util.ui("ENC_COND_CHAOS", op=m.group(1), val=m.group(2)))

    # Rogue_GetUmbralLevel() / Rogue_GetUmbral()
    for m in re.finditer(r'Rogue_GetUmbral(?:Level)?\s*\(\s*\)\s*(>=|<=|>|<|==|!=)\s*(\d+)', c):
        parts.append(util.ui("ENC_COND_UMBRAL", op=m.group(1), val=m.group(2)))

    # Rogue_GetIngots() >= N
    for m in re.finditer(r'Rogue_GetIngots\s*\(\s*\)\s*(>=|<=|>|<|==|!=)\s*(\d+)', c):
        parts.append(util.ui("ENC_COND_INGOTS", op=m.group(1), val=m.group(2)))

    # Rogue_GetFloor()
    for m in re.finditer(r'Rogue_GetFloor\s*\(\s*\)\s*(>=|<=|>|<|==|!=)\s*(\d+)', c):
        parts.append(util.ui("ENC_COND_FLOOR", op=m.group(1), val=str(int(m.group(2)) + 1)))

    # Active player count (e.g. EmergencyDispatch: count < 5)
    for m in re.finditer(r'\bcount\s*(>=|<=|>|<|==|!=)\s*(\d+)', c):
        parts.append(util.ui("ENC_COND_PLAYERS", op=m.group(1), val=m.group(2)))

    # GetURandomInt() % N
    m_rng = re.search(r'(!?)\s*\(?GetURandomInt\s*\(\s*\)\s*%\s*(\d+)\)?(?:\s*(==|!=|<|<=|>|>=)\s*(\d+))?', c)
    if m_rng:
        neg = bool(m_rng.group(1))
        mod = int(m_rng.group(2))
        op = m_rng.group(3)
        val = int(m_rng.group(4)) if m_rng.group(4) is not None else None
        if mod > 0:
            if op is None:
                pct = round((1 / mod if neg else (mod - 1) / mod) * 100)
            elif op == "==":
                pct = round((1 / mod) * 100)
            elif op == "!=":
                pct = round(((mod - 1) / mod) * 100)
            elif op == "<" and val is not None:
                pct = round((val / mod) * 100)
            elif op == "<=" and val is not None:
                pct = round(((val + 1) / mod) * 100)
            else:
                pct = round((1 / mod) * 100)
            parts.append(util.ui("ENC_COND_CHANCE", pct=pct))

    if parts:
        return " & ".join(parts)
    return None


def _get_artifact_info(raw_name: str, source_key: str, artifact_map: dict[str, dict[str, Any]]) -> dict[str, Any]:
    name_loc = util.get_key(raw_name, silent=True)
    desc_loc = util.get_key(f"{raw_name} Desc", silent=True, empty_on_fail=True)
    info = artifact_map.get(raw_name)
    is_curse = bool(info and info.get("is_curse"))
    art_id = info.get("id") if info and not is_curse else None
    return {
        "name": name_loc,
        "raw_name": raw_name,
        "description": desc_loc,
        "artifact_id": art_id,
        "is_curse": is_curse,
    }


def _extract_chat_lines_with_conds(block: str) -> list[dict[str, str | None]]:
    """Extract CPrintToChatAll / PrintToChatAll lines (both literal and %t) along with any enclosing if(...) condition."""
    lines: list[dict[str, str | None]] = []
    # Scan line-by-line / statement-by-statement for if(...) guarding a single CPrintToChatAll or else
    pending_cond: str | None = None
    last_if_cond: str | None = None
    for raw_line in block.splitlines():
        s = raw_line.strip()
        if not s:
            continue
        m_if = re.match(r'if\s*\((.+)\)\s*\{?$', s)
        if m_if:
            c = _format_condition(m_if.group(1))
            pending_cond = c
            last_if_cond = c
            continue
        if re.match(r'else\b', s):
            pending_cond = util.ui("ENC_COND_OTHERWISE") if last_if_cond else None
            continue
        # %t phrase
        mt = re.search(r'C?PrintToChatAll\s*\(\s*"[^"]*%t[^"]*"\s*,\s*"([^"]+)"', s)
        if mt:
            key = mt.group(1)
            if key not in ("Cash Gained!", "Ingots Gained!", "Ingots Lost!"):
                txt = util.get_key(key, silent=True, empty_on_fail=True)
                if txt:
                    lines.append({"text": txt, "condition": pending_cond})
            pending_cond = None
            continue
        # Direct literal string (no %t)
        ml = re.search(r'C?PrintToChatAll\s*\(\s*"([^"]+)"\s*\)', s)
        if ml and "%t" not in ml.group(1):
            lines.append({"text": ml.group(1), "condition": pending_cond})
            pending_cond = None
            continue
        if s == "}":
            pending_cond = None
    return lines


def _extract_timer_story(
    timer_name: str,
    prefer_file: str | None,
    source_key: str,
    artifact_map: dict[str, dict[str, Any]],
) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    """Extract sequential story dialogues and end effects from a Timer_* function."""
    t_info = _lookup_func(timer_name, prefer_file=prefer_file)
    if not t_info:
        return [], []
    _, _, tbody = t_info
    if "PrintToChatAll" not in tbody:
        return [], []

    stories: list[dict[str, Any]] = []
    extra_effects: list[dict[str, Any]] = []

    # Check if there is an outer switch wrapping switch(progress) (e.g. Timer_OmegaVhxisYapping)
    prog_switches = list(re.finditer(r'switch\s*\(\s*progress\s*\)\s*\{', tbody))
    if len(prog_switches) > 1:
        for idx, sm in enumerate(prog_switches, start=1):
            close_b = _find_matching_brace(tbody, sm.end() - 1)
            sub = tbody[sm.start():close_b + 1]
            cases = _extract_switch_cases(sub, r'progress')
            lines: list[dict[str, str | None]] = []
            for k in sorted((k for k in cases if k.isdigit()), key=int):
                lines.extend(_extract_chat_lines_with_conds(cases[k]))
            if lines:
                stories.append({"title": util.ui("ENC_STORY_VARIANT", n=idx), "lines": lines})
    elif len(prog_switches) == 1:
        cases = _extract_switch_cases(tbody, r'progress')
        lines = []
        for k in sorted((k for k in cases if k.isdigit()), key=int):
            cblock = cases[k]
            lines.extend(_extract_chat_lines_with_conds(cblock))
            # Also extract any artifact/cash effects from the timer steps
            eff_res = _extract_effects_from_block(cblock, {}, source_key, artifact_map, depth=2, prefer_file=prefer_file)
            for ef in eff_res["effects"]:
                if ef not in extra_effects:
                    extra_effects.append(ef)
        if lines:
            stories.append({"title": util.ui("ENC_STORY_TITLE"), "lines": lines})

    return stories, extra_effects


def _extract_effects_from_block(
    block: str,
    choice_ctx: dict[str, str],
    source_key: str,
    artifact_map: dict[str, dict[str, Any]],
    battle_ingots: int | None = None,
    depth: int = 0,
    prefer_file: str | None = None,
) -> dict[str, Any]:
    lore: list[str] = []
    effects: list[dict[str, Any]] = []
    stories: list[dict[str, Any]] = []
    sub_vote: dict[str, Any] | None = None

    # Local string/array bindings inside the block
    local_env = dict(choice_ctx)

    # Check for nested Rogue_CreateGenericVote first and strip its section from effect scanning
    sub_m = re.search(r'Rogue_CreateGenericVote\s*\(\s*([^,]+)\s*,\s*([^)]+)\)', block)
    scan_block = block
    if sub_m and depth < 2:
        sub_cb = sub_m.group(1).strip()
        sub_title_raw = _resolve_str_expr(sub_m.group(2), local_env) or sub_m.group(2).strip().strip('"')
        sub_body = block[sub_m.start():]
        sub_vote = _parse_vote_body(
            sub_body,
            sub_cb,
            sub_title_raw,
            source_key,
            artifact_map,
            local_env,
            battle_ingots=battle_ingots,
            depth=depth + 1,
            prefer_file=prefer_file,
        )
        scan_block = block[:sub_m.start()]

    # Lore / chat messages: PrintToChatAll("%t", "Key") or CPrintToChatAll("{...}%t", "Key")
    for m in re.finditer(r'C?PrintToChatAll\s*\(\s*"[^"]*%t[^"]*"\s*,\s*"([^"]+)"', scan_block):
        key = m.group(1)
        if key in ("Cash Gained!", "Ingots Gained!", "Ingots Lost!"):
            continue
        text = util.get_key(key, silent=True, empty_on_fail=True)
        if text and text not in lore:
            lore.append(text)

    # Direct literal chat messages: CPrintToChatAll("{snow}...")
    for m in re.finditer(r'C?PrintToChatAll\s*\(\s*"([^"]+)"\s*\)', scan_block):
        txt = m.group(1)
        if "%t" not in txt and txt not in lore:
            lore.append(txt)

    # Timer-based story sequences: CreateTimer(..., Timer_Func, ...)
    if depth < 2:
        for m in re.finditer(r'CreateTimer\s*\(\s*[^,]+,\s*([A-Za-z0-9_]+)', scan_block):
            t_stories, t_effects = _extract_timer_story(m.group(1), prefer_file, source_key, artifact_map)
            stories.extend(t_stories)
            effects.extend(t_effects)

    # Give named artifact
    for m in re.finditer(r'Rogue_GiveNamedArtifact\s*\(\s*([^,)]+)', scan_block):
        arg = m.group(1).strip()
        if arg == "artifact.Name":
            continue  # handled via Rogue_GetRandomArtifact below
        if "[" in arg:
            arr_name = arg.split("[")[0].strip()
            if arr_name in _SP_ARRAYS:
                pool = [_get_artifact_info(a, source_key, artifact_map) for a in _SP_ARRAYS[arr_name]]
                effects.append({
                    "type": "random_artifact_pool",
                    "text": util.ui("ENC_EFF_RANDOM_POOL", count=len(pool)),
                    "pool": pool,
                })
                continue
        resolved = _resolve_str_expr(arg, local_env)
        if resolved:
            art = _get_artifact_info(resolved, source_key, artifact_map)
            effects.append({
                "type": "give_curse" if art["is_curse"] else "give_artifact",
                "text": util.ui("ENC_EFF_GIVE_CURSE" if art["is_curse"] else "ENC_EFF_GIVE_ARTIFACT", name=art["name"]),
                "artifact": art,
            })

    # Remove named artifact
    for m in re.finditer(r'Rogue_RemoveNamedArtifact\s*\(\s*([^,)]+)', scan_block):
        arg = m.group(1).strip()
        resolved = _resolve_str_expr(arg, local_env)
        if resolved:
            if resolved.startswith("$"):
                effects.append({
                    "type": "remove_artifact",
                    "text": util.ui("ENC_EFF_REMOVE_ARTIFACT", name=util.ui("ENC_DYN_OWNED_ARTIFACT")),
                })
            else:
                art = _get_artifact_info(resolved, source_key, artifact_map)
                effects.append({
                    "type": "remove_artifact",
                    "text": util.ui("ENC_EFF_REMOVE_ARTIFACT", name=art["name"]),
                    "artifact": art,
                })

    # Random artifact
    for m in re.finditer(r'Rogue_GetRandomArtifact\s*\(([^)]*)\)', scan_block):
        args = _split_top_level_args(m.group(1))
        max_cost = args[2] if len(args) >= 3 and args[2].lstrip("-").isdigit() and int(args[2]) > 0 else None
        if max_cost:
            effects.append({
                "type": "random_artifact",
                "text": util.ui("ENC_EFF_RANDOM_ARTIFACT_COST", cost=max_cost),
            })
        else:
            effects.append({
                "type": "random_artifact",
                "text": util.ui("ENC_EFF_RANDOM_ARTIFACT"),
            })

    # Ingots
    for m in re.finditer(r'Rogue_AddIngots\s*\(\s*([^,)]+)(?:\s*,[^)]*)?\s*\)', scan_block):
        val_expr = m.group(1).strip()
        if re.fullmatch(r'-?\d+', val_expr):
            v = int(val_expr)
            if v > 0:
                effects.append({"type": "ingots", "text": util.ui("ENC_EFF_GAIN_INGOTS", val=v)})
            elif v < 0:
                effects.append({"type": "ingots_loss", "text": util.ui("ENC_EFF_SPEND_INGOTS", val=abs(v))})
        else:
            effects.append({"type": "ingots", "text": util.ui("ENC_EFF_MOD_INGOTS", expr=val_expr)})

    # Cash
    for m in re.finditer(r'GiveCash\s*\(\s*(-?\d+)\s*\)', scan_block):
        v = int(m.group(1))
        effects.append({"type": "cash", "text": util.ui("ENC_EFF_GAIN_CASH", val=f"{v:,}")})

    # Credits
    for m in re.finditer(r'GrantAllPlayersCredits_Rogue\s*\(\s*(-?\d+)\s*\)', scan_block):
        v = int(m.group(1))
        effects.append({"type": "credits", "text": util.ui("ENC_EFF_GAIN_CREDITS", val=v)})

    # Chaos
    for m in re.finditer(r'Rogue_AddChaos\s*\(\s*(\d+)(?:\s*,[^)]*)?\s*\)', scan_block):
        effects.append({"type": "chaos_up", "text": util.ui("ENC_EFF_ADD_CHAOS", val=m.group(1))})
    for m in re.finditer(r'Rogue_RemoveChaos\s*\(\s*(\d+)(?:\s*,[^)]*)?\s*\)', scan_block):
        effects.append({"type": "chaos_down", "text": util.ui("ENC_EFF_REMOVE_CHAOS", val=m.group(1))})

    # Umbral
    for m in re.finditer(r'Rogue_AddUmbral\s*\(\s*(-?\d+)(?:\s*,[^)]*)?\s*\)', scan_block):
        v = int(m.group(1))
        if v > 0:
            effects.append({"type": "umbral_up", "text": util.ui("ENC_EFF_ADD_UMBRAL", val=v)})
        elif v < 0:
            effects.append({"type": "umbral_down", "text": util.ui("ENC_EFF_REMOVE_UMBRAL", val=abs(v))})

    # Ready ammo
    for m in re.finditer(r'Ammo_Count_Ready\s*(\+=|-=)\s*(\d+)', scan_block):
        op, val = m.group(1), m.group(2)
        key = "ENC_EFF_GAIN_AMMO" if op == "+=" else "ENC_EFF_LOSE_AMMO"
        effects.append({"type": "ammo", "text": util.ui(key, val=val)})

    # Battle start
    if re.search(r'Rogue_StartThisBattle\s*\(', scan_block):
        bi_m = re.search(r'Rogue_SetBattleIngots\s*\(\s*(\d+)\s*\)', scan_block)
        bi = int(bi_m.group(1)) if bi_m else battle_ingots
        if bi:
            effects.append({"type": "battle", "text": util.ui("ENC_EFF_START_BATTLE_INGOTS", val=bi)})
        else:
            effects.append({"type": "battle", "text": util.ui("ENC_EFF_START_BATTLE")})

    # Store randomize
    if re.search(r'Store_RandomizeNPCStore\s*\(', scan_block):
        effects.append({"type": "store", "text": util.ui("ENC_EFF_RANDOMIZE_STORE")})

    # Extra stage
    if re.search(r'Rogue_AddExtraStage\s*\(', scan_block):
        effects.append({"type": "extra_stage", "text": util.ui("ENC_EFF_EXTRA_STAGE")})

    # Respawn players
    if re.search(r'TF2_RespawnPlayer\s*\(', scan_block):
        effects.append({"type": "respawn", "text": util.ui("ENC_EFF_RESPAWN")})

    # Force player loss
    if re.search(r'ForcePlayerLoss\s*\(', scan_block):
        effects.append({"type": "force_loss", "text": util.ui("ENC_EFF_FORCE_LOSS")})

    # Delegated RiftConsume call (e.g. Pool of Clarity Option 1)
    if re.search(r'Rogue_Encounter_RiftConsume\s*\(', scan_block):
        effects.append({"type": "remove_artifact", "text": util.ui("ENC_DYN_RIFT_CONSUME_DESC")})

    return {
        "lore": lore,
        "effects": effects,
        "stories": stories,
        "sub_vote": sub_vote,
    }


def _parse_outcome_branches(
    block: str,
    choice_ctx: dict[str, str],
    source_key: str,
    artifact_map: dict[str, dict[str, Any]],
    battle_ingots: int | None = None,
    depth: int = 0,
    prefer_file: str | None = None,
) -> dict[str, Any]:
    """Parse a case block, detecting if/else outcome branches (e.g. Chaos level or RNG)."""
    # Check if there's an if (...) { ... } else { ... } with a meaningful gameplay condition
    branches: list[dict[str, Any]] = []
    pos = 0
    remaining_parts: list[str] = []

    while pos < len(block):
        m = re.search(r'\bif\s*\(', block[pos:])
        if not m:
            remaining_parts.append(block[pos:])
            break
        if_start = pos + m.start()
        cond_open = pos + m.end() - 1
        cond_close = _find_matching_paren(block, cond_open)
        cond_str = block[cond_open + 1:cond_close]
        cond_label = _format_condition(cond_str)

        # Find body of if
        after_cond = cond_close + 1
        while after_cond < len(block) and block[after_cond].isspace():
            after_cond += 1
        if after_cond < len(block) and block[after_cond] == "{":
            body_end = _find_matching_brace(block, after_cond)
            if_body = block[after_cond + 1:body_end]
            next_pos = body_end + 1
        else:
            semi = block.find(";", after_cond)
            if semi == -1:
                semi = len(block) - 1
            if_body = block[after_cond:semi + 1]
            next_pos = semi + 1

        # Check for chained else if / else
        else_branches: list[tuple[str | None, str]] = []
        scan_pos = next_pos
        while True:
            ws = scan_pos
            while ws < len(block) and block[ws].isspace():
                ws += 1
            if not block[ws:].startswith("else"):
                break
            after_else = ws + 4
            if after_else < len(block) and (block[after_else].isalnum() or block[after_else] == "_"):
                break
            while after_else < len(block) and block[after_else].isspace():
                after_else += 1
            if block[after_else:].startswith("if") and (
                after_else + 2 >= len(block) or not (block[after_else + 2].isalnum() or block[after_else + 2] == "_")
            ):
                p_open = block.find("(", after_else)
                p_close = _find_matching_paren(block, p_open)
                ec_str = block[p_open + 1:p_close]
                ec_label = _format_condition(ec_str) or util.ui("ENC_COND_OTHERWISE")
                b_start = p_close + 1
                while b_start < len(block) and block[b_start].isspace():
                    b_start += 1
                if b_start < len(block) and block[b_start] == "{":
                    b_end = _find_matching_brace(block, b_start)
                    e_body = block[b_start + 1:b_end]
                    scan_pos = b_end + 1
                else:
                    semi = block.find(";", b_start)
                    if semi == -1:
                        semi = len(block) - 1
                    e_body = block[b_start:semi + 1]
                    scan_pos = semi + 1
                else_branches.append((ec_label, e_body))
            else:
                if after_else < len(block) and block[after_else] == "{":
                    b_end = _find_matching_brace(block, after_else)
                    e_body = block[after_else + 1:b_end]
                    scan_pos = b_end + 1
                else:
                    semi = block.find(";", after_else)
                    if semi == -1:
                        semi = len(block) - 1
                    e_body = block[after_else:semi + 1]
                    scan_pos = semi + 1
                else_branches.append((util.ui("ENC_COND_OTHERWISE"), e_body))
                break

        if cond_label:
            remaining_parts.append(block[pos:if_start])
            b_if = _extract_effects_from_block(if_body, choice_ctx, source_key, artifact_map, battle_ingots, depth, prefer_file)
            if b_if["lore"] or b_if["effects"] or b_if["stories"] or b_if["sub_vote"]:
                branches.append({"condition": cond_label, **b_if})
            for el_label, el_body in else_branches:
                b_el = _extract_effects_from_block(el_body, choice_ctx, source_key, artifact_map, battle_ingots, depth, prefer_file)
                if b_el["lore"] or b_el["effects"] or b_el["stories"] or b_el["sub_vote"]:
                    branches.append({"condition": el_label, **b_el})
            pos = scan_pos
        else:
            remaining_parts.append(block[pos:next_pos])
            pos = next_pos

    base = _extract_effects_from_block("".join(remaining_parts), choice_ctx, source_key, artifact_map, battle_ingots, depth, prefer_file)
    base["branches"] = branches
    return base


def _extract_switch_cases(body: str, switch_var_pattern: str) -> dict[str, str]:
    """Extract {case_key: block} for switch(index) or switch(StringToInt(vote.Config))."""
    m = re.search(rf'switch\s*\(\s*{switch_var_pattern}\s*\)\s*\{{', body)
    if not m:
        return {}
    open_b = m.end() - 1
    close_b = _find_matching_brace(body, open_b)
    sw_body = body[open_b + 1:close_b]

    cases: dict[str, str] = {}
    # Find top-level case X: / default: inside switch body
    depth = 0
    in_str = False
    markers: list[tuple[int, int, str]] = []
    i = 0
    n = len(sw_body)
    while i < n:
        ch = sw_body[i]
        if in_str:
            if ch == "\\" and i + 1 < n:
                i += 2
                continue
            if ch == '"':
                in_str = False
        else:
            if ch == '"':
                in_str = True
            elif ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
            elif depth == 0:
                cm = re.match(r'case\s+([^:]+):', sw_body[i:])
                if cm:
                    markers.append((i, i + cm.end(), cm.group(1).strip()))
                    i += cm.end()
                    continue
                dm = re.match(r'default\s*:', sw_body[i:])
                if dm:
                    markers.append((i, i + dm.end(), "default"))
                    i += dm.end()
                    continue
        i += 1

    for idx, (_, content_start, label) in enumerate(markers):
        content_end = markers[idx + 1][0] if idx + 1 < len(markers) else len(sw_body)
        # Support multi-value cases like "case 0, 1:"
        for sub_label in [x.strip() for x in label.split(",")]:
            cases[sub_label] = sw_body[content_start:content_end]
    return cases


def _invert_simple_condition(cond_expr: str) -> str | None:
    c = re.sub(r"\s+", " ", cond_expr.strip())
    m = re.fullmatch(r'count\s*<\s*(\d+)', c)
    if m:
        return util.ui("ENC_COND_PLAYERS", op="≥", val=m.group(1))
    m = re.fullmatch(r'count\s*>\s*(\d+)', c)
    if m:
        return util.ui("ENC_COND_PLAYERS", op="≤", val=m.group(1))
    return None


def _extract_shop_tiers(
    shop_body: str,
    source_key: str,
    artifact_map: dict[str, dict[str, Any]],
) -> list[dict[str, Any]]:
    """Extract possible shop artifacts grouped by price tier from ShopListing.PushArray logic."""
    if "ShopListing" not in shop_body:
        return []

    seen_prices: list[int] = []
    for m in re.finditer(r'Rogue_GetRandomArtifact\s*\(([^)]*)\)', shop_body):
        args = _split_top_level_args(m.group(1))
        price = -1
        if len(args) >= 3 and re.fullmatch(r'-?\d+', args[2].strip()):
            price = int(args[2].strip())
        if price not in seen_prices:
            seen_prices.append(price)

    special_items: list[str] = []
    for m in re.finditer(r'Rogue_GetNamedArtifact\s*\(\s*"([^"]+)"', shop_body):
        if m.group(1) not in special_items:
            special_items.append(m.group(1))

    # Sort numeric price tiers ascending, with -1 (drop pool) at the end
    numeric_prices = sorted(p for p in seen_prices if p > 0)
    has_drop_pool = -1 in seen_prices

    effects: list[dict[str, Any]] = []
    for price in numeric_prices:
        pool = [
            _get_artifact_info(raw, source_key, artifact_map)
            for raw, info in artifact_map.items()
            if not info.get("is_curse") and info.get("shopcost") == price
        ]
        pool.sort(key=lambda x: x["name"])
        if pool:
            effects.append({
                "type": "random_artifact_pool",
                "text": util.ui("ENC_SHOP_TIER_PRICE", cost=price, count=len(pool)),
                "pool": pool,
            })

    if has_drop_pool:
        pool = [
            _get_artifact_info(raw, source_key, artifact_map)
            for raw, info in artifact_map.items()
            if not info.get("is_curse") and (info.get("dropchance") or 0) > 0
        ]
        pool.sort(key=lambda x: x["name"])
        if pool:
            effects.append({
                "type": "random_artifact_pool",
                "text": util.ui("ENC_SHOP_TIER_DROP", count=len(pool)),
                "pool": pool,
            })

    if special_items:
        pool = [_get_artifact_info(raw, source_key, artifact_map) for raw in special_items]
        effects.append({
            "type": "random_artifact_pool",
            "text": util.ui("ENC_SHOP_TIER_SPECIAL"),
            "pool": pool,
        })

    return effects


def _extract_bool_var_conditions(body: str) -> dict[str, str]:
    """Map local bool variables (e.g. bool twirl = Rogue_HasNamedArtifact(...);) to condition labels."""
    var_conds: dict[str, str] = {}
    for m in re.finditer(r'bool\s+([A-Za-z0-9_]+)\s*=\s*([^;]+);', body):
        vname, expr = m.group(1), m.group(2)
        lbl = _format_condition(expr)
        if lbl:
            var_conds[vname] = lbl

    # Detect item-scan loops that set a bool flag (e.g. kalm = true; inside if(... Items_HasNamedItem ...))
    pos = 0
    while pos < len(body):
        m = re.search(r'\bif\s*\(', body[pos:])
        if not m:
            break
        po = pos + m.end() - 1
        pc = _find_matching_paren(body, po)
        cond_expr = body[po + 1:pc]
        after = pc + 1
        while after < len(body) and body[after].isspace():
            after += 1
        if after < len(body) and body[after] == "{" and "Items_HasNamedItem" in cond_expr:
            be = _find_matching_brace(body, after)
            inner = body[after + 1:be]
            assign = re.search(r'\b([A-Za-z0-9_]+)\s*=\s*true\s*;', inner)
            if assign:
                vname = assign.group(1)
                parts: list[str] = []
                # Check if enclosed in if(outer_bool)
                prefix = body[max(0, pos - 180):pos]
                om = re.search(r'if\s*\(\s*([A-Za-z0-9_]+)\s*\)\s*\{\s*for\b', prefix)
                if om and om.group(1) in var_conds:
                    parts.append(var_conds[om.group(1)])
                for im in re.finditer(r'Items_HasNamedItem\s*\([^,]+,\s*([^)]+)\s*\)', cond_expr):
                    raw = _resolve_str_expr(im.group(1)) or im.group(1).strip().strip('"')
                    parts.append(util.ui("ENC_COND_HAS_ITEM", item=util.get_key(raw, silent=True)))
                if parts:
                    var_conds[vname] = " & ".join(parts)
            pos = be + 1
        else:
            pos = pc + 1
    return var_conds


def _extract_conditional_vote_branches(body: str) -> list[tuple[str, str]] | None:
    """If body has top-level if/else if/else branches each containing Rogue_CreateGenericVote, extract (cond_label, branch_body)."""
    if len(re.findall(r'Rogue_CreateGenericVote\s*\(', body)) < 2:
        return None

    var_conds = _extract_bool_var_conditions(body)
    branches: list[tuple[str, str]] = []
    pos = 0
    while pos < len(body):
        m = re.search(r'\bif\s*\(', body[pos:])
        if not m:
            break
        cond_open = pos + m.end() - 1
        cond_close = _find_matching_paren(body, cond_open)
        cond_str = body[cond_open + 1:cond_close].strip()

        after = cond_close + 1
        while after < len(body) and body[after].isspace():
            after += 1
        if after >= len(body) or body[after] != "{":
            pos = cond_close + 1
            continue
        b_end = _find_matching_brace(body, after)
        b_body = body[after + 1:b_end]

        if "Rogue_CreateGenericVote" not in b_body:
            pos = b_end + 1
            continue

        # Collect this if + all chained else if / else blocks
        def _label_for(expr: str) -> str:
            lbl = _format_condition(expr)
            if lbl:
                return lbl
            if expr in var_conds:
                return var_conds[expr]
            return expr

        branches.append((_label_for(cond_str), b_body))
        scan = b_end + 1
        while True:
            ws = scan
            while ws < len(body) and body[ws].isspace():
                ws += 1
            if not body[ws:].startswith("else"):
                break
            ae = ws + 4
            if ae < len(body) and (body[ae].isalnum() or body[ae] == "_"):
                break
            while ae < len(body) and body[ae].isspace():
                ae += 1
            if body[ae:].startswith("if") and (ae + 2 >= len(body) or not (body[ae + 2].isalnum() or body[ae + 2] == "_")):
                po = body.find("(", ae)
                pc = _find_matching_paren(body, po)
                ec = body[po + 1:pc].strip()
                bs = pc + 1
                while bs < len(body) and body[bs].isspace():
                    bs += 1
                be = _find_matching_brace(body, bs)
                eb = body[bs + 1:be]
                if "Rogue_CreateGenericVote" in eb:
                    branches.append((_label_for(ec), eb))
                scan = be + 1
            else:
                be = _find_matching_brace(body, ae)
                eb = body[ae + 1:be]
                if "Rogue_CreateGenericVote" in eb:
                    branches.append((util.ui("ENC_COND_OTHERWISE"), eb))
                scan = be + 1
                break
        break

    return branches if len(branches) >= 2 else None


def _select_cfg0_branch(cb_body: str, has_cfg: bool) -> str:
    """Resolve top-level if/else-if/else chains that branch on vote.Config[0].

    Handles both:
    - if(vote.Config[0]) { A } else { B }
    - if(StrEqual(vote.Config, "X")) { A } else if(vote.Config[0]) { B } else { C }
    """
    m = re.match(r'\s*if\s*\(', cb_body)
    if not m:
        return cb_body

    # Parse the top-level if / else if / else chain
    branches: list[tuple[str | None, str]] = []  # (cond_or_None_for_else, body)
    p_open = m.end() - 1
    p_close = _find_matching_paren(cb_body, p_open)
    cond = cb_body[p_open + 1:p_close].strip()
    after = p_close + 1
    while after < len(cb_body) and cb_body[after].isspace():
        after += 1
    if after >= len(cb_body) or cb_body[after] != "{":
        return cb_body
    b_close = _find_matching_brace(cb_body, after)
    branches.append((cond, cb_body[after + 1:b_close]))

    scan = b_close + 1
    while True:
        ws = scan
        while ws < len(cb_body) and cb_body[ws].isspace():
            ws += 1
        if not cb_body[ws:].startswith("else"):
            break
        ae = ws + 4
        if ae < len(cb_body) and (cb_body[ae].isalnum() or cb_body[ae] == "_"):
            break
        while ae < len(cb_body) and cb_body[ae].isspace():
            ae += 1
        if cb_body[ae:].startswith("if") and (ae + 2 >= len(cb_body) or not (cb_body[ae + 2].isalnum() or cb_body[ae + 2] == "_")):
            po = cb_body.find("(", ae)
            if po == -1:
                break
            pc = _find_matching_paren(cb_body, po)
            ec = cb_body[po + 1:pc].strip()
            bs = pc + 1
            while bs < len(cb_body) and cb_body[bs].isspace():
                bs += 1
            if bs >= len(cb_body) or cb_body[bs] != "{":
                break
            be = _find_matching_brace(cb_body, bs)
            branches.append((ec, cb_body[bs + 1:be]))
            scan = be + 1
        else:
            if ae < len(cb_body) and cb_body[ae] == "{":
                be = _find_matching_brace(cb_body, ae)
                branches.append((None, cb_body[ae + 1:be]))
                scan = be + 1
            break

    cfg0_idx = next(
        (i for i, (c, _) in enumerate(branches) if c is not None and re.fullmatch(r'vote\d*\.Config\s*\[\s*0\s*\]', c)),
        None,
    )
    if cfg0_idx is None:
        return cb_body

    else_body = next((b for c, b in branches if c is None), "")

    if cfg0_idx == 0:
        return branches[0][1] if has_cfg else else_body

    # Earlier branches before `else if (vote.Config[0])` must require a non-empty vote.Config (e.g. StrEqual)
    if not all(c is not None and re.search(r'\bStrEqual\s*\(\s*vote\d*\.Config\s*,', c) for c, _ in branches[:cfg0_idx]):
        return cb_body

    if not has_cfg:
        return else_body

    # When has_cfg is True, vote.Config[0] is guaranteed truthy, so the chain ends at cfg0_idx (as `else`)
    rebuilt: list[str] = []
    for i in range(cfg0_idx):
        c, b = branches[i]
        kw = "if" if i == 0 else "else if"
        rebuilt.append(f"{kw} ({c}) {{{b}}}")
    rebuilt.append(f"else {{{branches[cfg0_idx][1]}}}")
    return "\n".join(rebuilt)


def _parse_vote_body(
    body: str,
    cb_name: str,
    title_raw: str,
    source_key: str,
    artifact_map: dict[str, dict[str, Any]],
    env: dict[str, str] | None = None,
    battle_ingots: int | None = None,
    depth: int = 0,
    prefer_file: str | None = None,
    shop_tiers: list[dict[str, Any]] | None = None,
) -> dict[str, Any]:
    """Parse vote choices from a function body containing Rogue_CreateGenericVote + PushArray calls."""
    env = dict(env or {})
    title_loc = util.get_key(title_raw, silent=True)

    # Cut body from Rogue_CreateGenericVote to Rogue_StartGenericVote (if present)
    v_start = body.find("Rogue_CreateGenericVote")
    if v_start != -1:
        v_end = body.find("Rogue_StartGenericVote", v_start)
        vote_section = body[v_start:v_end if v_end != -1 else len(body)]
    else:
        vote_section = body

    # Walk vote_section tracking block stack (if / for) and vote field assignments
    choices: list[dict[str, Any]] = []
    cur_vote: dict[str, str] = {"name": "", "desc": "", "config": "", "append": "", "locked_hint": ""}

    # Find all PushArray positions and their enclosing if/for conditions
    # Simple block-aware scanner over vote_section
    block_stack: list[tuple[str, str | None]] = []  # ("if"|"for"|"other", cond_or_none)
    i = 0
    n = len(vote_section)
    stmt_buf: list[str] = []
    in_str = False
    locked_in_cur_block = False

    def _apply_stmt(stmt: str):
        nonlocal locked_in_cur_block
        s = stmt.strip()
        if not s:
            return
        if re.match(r'vote\d*\.Locked\s*=\s*true$', s):
            locked_in_cur_block = True
            return
        if re.match(r'vote\d*\.Locked\s*=\s*false$', s):
            locked_in_cur_block = False
            cur_vote["locked_hint"] = ""
            return
        # strcopy(vote.Field, sizeof(...), expr)
        m = re.match(r'strcopy\s*\(\s*vote\d*\.(Name|Desc|Config|Append)\s*,\s*[^,]+,\s*(.+)\)$', s, re.S)
        if m:
            field = m.group(1).lower()
            expr = m.group(2).strip()
            val = _resolve_str_expr(expr, env)
            resolved = val if val is not None else f"${expr}"
            if field == "append" and locked_in_cur_block:
                hint = _translate_append(resolved, strip_parens=True)
                if hint and hint not in cur_vote["locked_hint"]:
                    cur_vote["locked_hint"] = f"{cur_vote['locked_hint']} / {hint}" if cur_vote["locked_hint"] else hint
            else:
                cur_vote[field] = resolved
            return
        # Format / FormatEx(vote.Field, sizeof(...), "fmt", ...)
        m = re.match(r'Format(?:Ex)?\s*\(\s*vote\d*\.(Name|Desc|Config|Append)\s*,\s*[^,]+,\s*"([^"]+)"(.*)\)$', s, re.S)
        if m:
            field = m.group(1).lower()
            fmt = m.group(2)
            if field == "append" and locked_in_cur_block:
                hint = _translate_append(fmt, strip_parens=True)
                if hint and hint not in cur_vote["locked_hint"]:
                    cur_vote["locked_hint"] = f"{cur_vote['locked_hint']} / {hint}" if cur_vote["locked_hint"] else hint
            else:
                cur_vote[field] = fmt
            return
        # vote.Field[0] = 0 or 1
        m = re.match(r'vote\d*\.(Name|Desc|Config|Append)\s*\[\s*0\s*\]\s*=\s*(\d+)$', s)
        if m:
            field = m.group(1).lower()
            val = m.group(2)
            cur_vote[field] = "" if val == "0" else val
            return
        # IntToString(val, vote.Config, ...)
        m = re.match(r'IntToString\s*\(\s*([^,]+)\s*,\s*vote\d*\.(Name|Desc|Config|Append)', s)
        if m:
            cur_vote[m.group(2).lower()] = m.group(1).strip()
            return
        # list.PushArray(vote)
        if re.search(r'\.PushArray\s*\(\s*vote\d*\s*\)', s):
            in_loop = any(kind == "for" for kind, _ in block_stack)
            conds = [c for kind, c in block_stack if kind == "if" and c]
            if cur_vote["locked_hint"]:
                conds.append(cur_vote["locked_hint"])
            choices.append({
                "raw_name": cur_vote["name"],
                "raw_desc": cur_vote["desc"],
                "config": cur_vote["config"],
                "append": cur_vote["append"],
                "condition": " & ".join(conds) if conds else None,
                "dynamic": in_loop,
            })
            cur_vote["locked_hint"] = ""
            cur_vote["append"] = ""
            locked_in_cur_block = False

    pending_block: tuple[str, str | None] | None = None
    last_if_raw: str | None = None
    while i < n:
        ch = vote_section[i]
        if in_str:
            stmt_buf.append(ch)
            if ch == "\\" and i + 1 < n:
                i += 1
                stmt_buf.append(vote_section[i])
            elif ch == '"':
                in_str = False
            i += 1
            continue

        if ch == '"':
            in_str = True
            stmt_buf.append(ch)
            i += 1
            continue

        # Detect if (...) or for (...)
        if not "".join(stmt_buf).strip():
            m_if = re.match(r'if\s*\(', vote_section[i:])
            if m_if:
                p_open = i + m_if.end() - 1
                p_close = _find_matching_paren(vote_section, p_open)
                raw_cond = vote_section[p_open + 1:p_close]
                last_if_raw = raw_cond
                cond_text = _format_condition(raw_cond)
                pending_block = ("if", cond_text)
                i = p_close + 1
                continue
            m_for = re.match(r'(?:for|while)\s*\(', vote_section[i:])
            if m_for:
                p_open = i + m_for.end() - 1
                p_close = _find_matching_paren(vote_section, p_open)
                pending_block = ("for", None)
                i = p_close + 1
                continue
            m_else = re.match(r'else\b', vote_section[i:])
            if m_else:
                inv = _invert_simple_condition(last_if_raw) if last_if_raw else None
                pending_block = ("if", inv)
                last_if_raw = None
                i += m_else.end()
                continue

        if ch == "{":
            if "".join(stmt_buf).strip():
                _apply_stmt("".join(stmt_buf))
                stmt_buf = []
            block_stack.append(pending_block or ("other", None))
            pending_block = None
            i += 1
            continue
        if ch == "}":
            if "".join(stmt_buf).strip():
                _apply_stmt("".join(stmt_buf))
                stmt_buf = []
            if block_stack:
                block_stack.pop()
            pending_block = None
            i += 1
            continue
        if ch == ";":
            stmt = "".join(stmt_buf)
            stmt_buf = []
            if pending_block:
                block_stack.append(pending_block)
                _apply_stmt(stmt)
                block_stack.pop()
                pending_block = None
            else:
                _apply_stmt(stmt)
            i += 1
            continue

        stmt_buf.append(ch)
        i += 1

    # Now resolve display fields + callback outcomes for each choice
    cb_info = _lookup_func(cb_name, prefer_file=prefer_file)
    cb_body = cb_info[2] if cb_info else ""
    index_is_config = bool(re.search(r'\bindex\s*=\s*StringToInt\s*\(\s*vote\.Config\s*\)', cb_body))
    index_cases = {} if index_is_config else _extract_switch_cases(cb_body, r'index')
    config_cases = (
        _extract_switch_cases(cb_body, r'index')
        if index_is_config
        else _extract_switch_cases(cb_body, r'StringToInt\s*\(\s*vote\.Config\s*\)')
    )

    uses_collection = "Rogue_GetCurrentCollection" in vote_section
    parsed_choices: list[dict[str, Any]] = []
    for idx, ch_data in enumerate(choices):
        raw_name = ch_data["raw_name"]
        raw_desc = ch_data["raw_desc"]
        cfg = ch_data["config"]
        append_str = ch_data.get("append", "")
        is_dynamic = raw_name.startswith("$")

        preview_artifact = None
        if is_dynamic:
            # Dynamic loop item (e.g. Shop listing, random artifact, owned artifact)
            if "Shop" in cb_name or "ShopListing" in raw_name or "Shop" in title_raw:
                disp_name = util.ui("ENC_DYN_SHOP_ITEM")
                disp_desc = util.ui("ENC_DYN_SHOP_DESC")
            elif "Printer" in cb_name or "Printer" in title_raw:
                disp_name = util.ui("ENC_DYN_OWNED_ARTIFACT")
                disp_desc = util.ui("ENC_DYN_PRINTER_DESC")
            elif "Rift" in cb_name or "PoolOfClarity" in cb_name:
                disp_name = util.ui("ENC_DYN_OWNED_ARTIFACT")
                disp_desc = util.ui("ENC_DYN_RIFT_CONSUME_DESC")
            elif "FortituousOpportunity" in cb_name:
                disp_name = util.ui("ENC_DYN_OWNED_ARTIFACT")
                disp_desc = util.ui("ENC_DYN_TRADE_DESC")
            elif uses_collection:
                disp_name = util.ui("ENC_DYN_OWNED_ARTIFACT")
                disp_desc = util.ui("ENC_DYN_OWNED_ARTIFACT_DESC")
            else:
                disp_name = util.ui("ENC_DYN_RANDOM_ARTIFACT")
                disp_desc = util.ui("ENC_DYN_RANDOM_ARTIFACT_DESC")
        else:
            disp_name = util.get_key(raw_name, silent=True)
            if append_str and "%" not in append_str and not append_str.startswith("$"):
                disp_name = f"{disp_name}{_translate_append(append_str)}"
            if raw_desc == "Artifact Config Info" and cfg and not cfg.startswith("$"):
                preview_artifact = _get_artifact_info(cfg, source_key, artifact_map)
                disp_desc = f"{preview_artifact['name']}\n{preview_artifact['description']}".strip()
            elif raw_desc == "Artifact Info" and raw_name:
                preview_artifact = _get_artifact_info(raw_name, source_key, artifact_map)
                disp_desc = preview_artifact["description"]
            elif raw_desc and not raw_desc.startswith("$"):
                disp_desc = util.get_key(raw_desc, silent=True, empty_on_fail=True)
            else:
                disp_desc = ""

        # Match callback outcome
        choice_ctx = {
            "vote.Name": raw_name,
            "vote.Config": cfg,
            "votee.Name": raw_name,
            "votee.Config": cfg,
        }
        outcome: dict[str, Any] = {"lore": [], "effects": [], "stories": [], "branches": [], "sub_vote": None}

        # Select top-level if(vote.Config[0]) branch if present (e.g. Rogue_Vote_LostVillager)
        eff_cb_body = _select_cfg0_branch(cb_body, bool(cfg))
        eff_index_is_config = bool(re.search(r'\bindex\s*=\s*StringToInt\s*\(\s*vote\.Config\s*\)', eff_cb_body))
        eff_index_cases = {} if eff_index_is_config else _extract_switch_cases(eff_cb_body, r'index')
        eff_config_cases = (
            _extract_switch_cases(eff_cb_body, r'index')
            if eff_index_is_config
            else _extract_switch_cases(eff_cb_body, r'StringToInt\s*\(\s*vote\.Config\s*\)')
        )

        if cb_name == "Rogue_Crystalized_Warped_Subjects_Vote" and idx == 1:
            rep_info = _lookup_func("Rogue_Crystalized_Warped_Subjects_Repeat", prefer_file=prefer_file)
            if rep_info:
                _, _, rep_body = rep_info
                # Split on the 25% early-return branch vs the 75% repeat branch
                t_stories, t_effects = _extract_timer_story("Timer_AdvanceGulnLore", prefer_file, source_key, artifact_map)
                init_lore = []
                m_init = re.search(r'CPrintToChatAll\s*\(\s*"([^"]+)"\s*\)', rep_body)
                if m_init:
                    init_lore.append(m_init.group(1))
                bad_air = _get_artifact_info("Bad Lab Air", source_key, artifact_map)
                outcome["branches"] = [
                    {
                        "condition": util.ui("ENC_COND_CHANCE", pct=25),
                        "lore": init_lore,
                        "effects": t_effects,
                        "stories": t_stories,
                        "sub_vote": None,
                    },
                    {
                        "condition": util.ui("ENC_COND_OTHERWISE"),
                        "lore": [],
                        "effects": [
                            {
                                "type": "give_curse" if bad_air["is_curse"] else "give_artifact",
                                "text": util.ui("ENC_EFF_GIVE_CURSE" if bad_air["is_curse"] else "ENC_EFF_GIVE_ARTIFACT", name=bad_air["name"]),
                                "artifact": bad_air,
                            },
                            {
                                "type": "extra_stage",
                                "text": util.ui("ENC_EFF_REPEAT_VOTE"),
                            },
                        ],
                        "stories": [],
                        "sub_vote": None,
                    },
                ]
        elif cb_name == "Rogue_Vote_PastLore":
            chapters = [
                ("Chapter1", "Mazeat Saves", None),
                ("Chapter2", "Mazeat Lives", "Mazeat Saves"),
                ("Chapter3", "Mazeat Falls", "Mazeat Lives"),
            ]
            for ch_idx, (arr_key, reward_art, req_art) in enumerate(chapters, start=1):
                art = _get_artifact_info(reward_art, source_key, artifact_map)
                cond = (
                    util.ui("ENC_COND_HAS_ARTIFACT", artifact=util.get_key(req_art, silent=True))
                    if req_art
                    else util.ui("ENC_COND_OTHERWISE")
                )
                ch_stories = []
                if idx == 0 and arr_key in _SP_ARRAYS:
                    ch_lines = [{"text": line, "condition": None} for line in _SP_ARRAYS[arr_key]]
                    ch_title = _SP_ARRAYS[arr_key][0] if _SP_ARRAYS[arr_key] else f"Chapter {ch_idx}"
                    ch_stories.append({"title": ch_title, "lines": ch_lines})
                outcome["branches"].append({
                    "condition": f"Chapter {ch_idx} ({cond})",
                    "lore": [],
                    "effects": [
                        {
                            "type": "give_artifact",
                            "text": util.ui("ENC_EFF_GIVE_ARTIFACT", name=art["name"]),
                            "artifact": art,
                        }
                    ],
                    "stories": ch_stories,
                    "sub_vote": None,
                })
        elif cb_name == "Rogue_Vote_Prophecy2":
            if cfg == "1":
                if idx > 0:
                    art = _get_artifact_info("Kahmlstein Guidance", source_key, artifact_map)
                    outcome["effects"].append({
                        "type": "give_artifact",
                        "text": util.ui("ENC_EFF_GIVE_ARTIFACT", name=art["name"]),
                        "artifact": art,
                    })
                    outcome["effects"].append({"type": "chaos_down", "text": util.ui("ENC_EFF_REMOVE_CHAOS", val="50")})
                else:
                    art = _get_artifact_info("Unauthorized Ruina Gem", source_key, artifact_map)
                    outcome["effects"].append({
                        "type": "give_artifact",
                        "text": util.ui("ENC_EFF_GIVE_ARTIFACT", name=art["name"]),
                        "artifact": art,
                    })
            else:
                case_block = index_cases.get(str(idx), "")
                if case_block:
                    outcome = _parse_outcome_branches(
                        case_block, choice_ctx, source_key, artifact_map, battle_ingots, depth
                    )
        elif cb_name == "Rogue_Vote_EmergencyDispatch":
            if idx == 0:
                lore_txt = util.get_key("Emergency Dispatch Lore 2", silent=True, empty_on_fail=True)
                if lore_txt:
                    outcome["lore"].append(lore_txt)
                outcome["effects"].append({"type": "cash", "text": util.ui("ENC_DISPATCH_TEAM_CASH")})
            elif raw_name == "Emergency Dispatch Option 1a":
                for lk in ("Emergency Dispatch Lore 1c", "Emergency Dispatch Return 3"):
                    lt = util.get_key(lk, silent=True, empty_on_fail=True)
                    if lt:
                        outcome["lore"].append(lt)
                outcome["effects"].append({"type": "ingots", "text": util.ui("ENC_DISPATCH_BOB_RETURN")})
            else:
                outcome["effects"].append({"type": "battle", "text": util.ui("ENC_DISPATCH_PLAYER_EFFECT")})
                outcome["effects"].append({"type": "cash", "text": util.ui("ENC_DISPATCH_PLAYER_RETURN")})
        elif cb_name == "Rogue_Vote_BattleEncounter":
            if cfg == "1":
                eff_text = (
                    util.ui("ENC_EFF_START_BATTLE_INGOTS", val=battle_ingots)
                    if battle_ingots
                    else util.ui("ENC_EFF_START_BATTLE")
                )
                outcome["effects"].append({"type": "battle", "text": eff_text})
            else:
                outcome["effects"].append({"type": "leave", "text": util.ui("ENC_EFF_LEAVE")})
        elif cb_name == "Rogue_Vote_ItemEncounter":
            if cfg == "-1":
                outcome["effects"].append({"type": "leave", "text": util.ui("ENC_EFF_LEAVE")})
            elif is_dynamic:
                outcome["effects"].append({"type": "random_artifact", "text": util.ui("ENC_EFF_PICK_ARTIFACT")})
            elif raw_name:
                art = _get_artifact_info(raw_name, source_key, artifact_map)
                outcome["effects"].append({
                    "type": "give_curse" if art["is_curse"] else "give_artifact",
                    "text": util.ui("ENC_EFF_GIVE_ARTIFACT", name=art["name"]),
                    "artifact": art,
                })
        elif eff_index_cases:
            case_block = eff_index_cases.get(str(idx)) or eff_index_cases.get("default", "")
            if case_block:
                outcome = _parse_outcome_branches(
                    case_block, choice_ctx, source_key, artifact_map, battle_ingots, depth, prefer_file
                )
        elif eff_config_cases:
            case_block = eff_config_cases.get(cfg) or eff_config_cases.get("default", "")
            if case_block:
                outcome = _parse_outcome_branches(
                    case_block, choice_ctx, source_key, artifact_map, battle_ingots, depth, prefer_file
                )
        elif eff_cb_body:
            # Handle simple if(StrEqual(vote.Config, ...)) or single-branch callbacks
            if cfg == "-1" or raw_desc == "Leave this encounter":
                outcome["effects"].append({"type": "leave", "text": util.ui("ENC_EFF_LEAVE")})
            else:
                outcome = _parse_outcome_branches(
                    eff_cb_body, choice_ctx, source_key, artifact_map, battle_ingots, depth, prefer_file
                )

        # Attach shop item pools to dynamic shop choices
        if is_dynamic and shop_tiers and ("Shop" in cb_name or "Shop" in title_raw):
            outcome["effects"] = list(shop_tiers)

        # If dynamic choice has no parsed effects, add a helpful dynamic outcome
        if (
            is_dynamic
            and not outcome["lore"]
            and not outcome["effects"]
            and not outcome["branches"]
            and not outcome["sub_vote"]
        ):
            if "Shop" in cb_name or "Shop" in title_raw:
                outcome["effects"].append({"type": "store", "text": util.ui("ENC_DYN_SHOP_DESC")})
            elif "Printer" in cb_name or "Printer" in title_raw:
                outcome["effects"].append({"type": "random_artifact", "text": util.ui("ENC_DYN_PRINTER_DESC")})
            elif "Rift" in cb_name:
                outcome["effects"].append({"type": "remove_artifact", "text": util.ui("ENC_DYN_RIFT_CONSUME_DESC")})
            else:
                outcome["effects"].append({"type": "random_artifact", "text": util.ui("ENC_EFF_PICK_ARTIFACT")})

        # If leave option has no parsed effects/lore, add a clean "Leave encounter" note
        if (
            raw_desc == "Leave this encounter"
            and not outcome["lore"]
            and not outcome["effects"]
            and not outcome["branches"]
            and not outcome["sub_vote"]
        ):
            outcome["effects"].append({"type": "leave", "text": util.ui("ENC_EFF_LEAVE")})

        parsed_choices.append({
            "name": disp_name,
            "raw_name": raw_name if not is_dynamic else "",
            "desc": disp_desc,
            "condition": ch_data["condition"],
            "dynamic": is_dynamic,
            "preview_artifact": preview_artifact,
            "outcome": outcome,
        })

    return {
        "title": title_loc,
        "raw_title": title_raw,
        "choices": parsed_choices,
    }


def _parse_encounter_function(
    func_name: str,
    source_key: str,
    artifact_map: dict[str, dict[str, Any]],
) -> dict[str, Any] | None:
    if func_name in NON_CHOICE_FUNCS or func_name not in _SP_FUNCS:
        return None

    fname, _, body = _SP_FUNCS[func_name]

    # Check if encounter sets battle ingots
    bi_m = re.search(r'Rogue_SetBattleIngots\s*\(\s*(\d+)\s*\)', body)
    battle_ingots = int(bi_m.group(1)) if bi_m else None
    shop_tiers = _extract_shop_tiers(body, source_key, artifact_map)

    # Multi-branch conditional votes (e.g. Rogue_Encounter_Prophecy2)
    cond_branches = _extract_conditional_vote_branches(body)
    if cond_branches:
        variants: list[dict[str, Any]] = []
        for cond_label, branch_body in cond_branches:
            bm = re.search(r'Rogue_CreateGenericVote\s*\(\s*([^,]+)\s*,\s*([^)]+)\)', branch_body)
            if not bm:
                continue
            cb_name = bm.group(1).strip()
            title_raw = _resolve_str_expr(bm.group(2)) or bm.group(2).strip().strip('"')
            vdata = _parse_vote_body(
                branch_body, cb_name, title_raw, source_key, artifact_map,
                battle_ingots=battle_ingots, prefer_file=fname, shop_tiers=shop_tiers,
            )
            variants.append({
                "condition": cond_label,
                "lore": vdata["title"],
                "raw_lore": vdata["raw_title"],
                "choices": vdata["choices"],
            })
        if variants:
            return {
                "source_file": fname,
                "title": "",
                "raw_title": "",
                "choices": [],
                "variants": variants,
            }

    # Direct Rogue_CreateGenericVote
    m = re.search(r'Rogue_CreateGenericVote\s*\(\s*([^,]+)\s*,\s*([^)]+)\)', body)
    if m:
        cb_name = m.group(1).strip()
        title_raw = _resolve_str_expr(m.group(2)) or m.group(2).strip().strip('"')
        vote_data = _parse_vote_body(
            body, cb_name, title_raw, source_key, artifact_map,
            battle_ingots=battle_ingots, prefer_file=fname, shop_tiers=shop_tiers,
        )
        # Split EmergencyDispatch into nested player-count variants
        if func_name == "Rogue_Encounter_EmergencyDispatch" and len(vote_data["choices"]) >= 3:
            decline = vote_data["choices"][0]
            low_p = dict(vote_data["choices"][1], condition=None)
            high_p = dict(vote_data["choices"][2], condition=None)
            return {
                "source_file": fname,
                "title": vote_data["title"],
                "raw_title": vote_data["raw_title"],
                "choices": [],
                "variants": [
                    {
                        "condition": util.ui("ENC_COND_PLAYERS", op="<", val="5"),
                        "lore": "",
                        "raw_lore": "",
                        "choices": [decline, low_p],
                    },
                    {
                        "condition": util.ui("ENC_COND_PLAYERS", op="≥", val="5"),
                        "lore": "",
                        "raw_lore": "",
                        "choices": [decline, high_p],
                    },
                ],
            }
        return {"source_file": fname, **vote_data}

    # Helper delegation (e.g. StartShopVote, Rogue_Encounter_ParadoxShop_Internal, StartRiftVote, DowntimeRecreation, Rogue3Gamble)
    for call_m in re.finditer(r'\b([A-Za-z_][A-Za-z0-9_]*)\s*\(([^)]*)\)', body):
        helper = call_m.group(1)
        h_info = _lookup_func(helper, prefer_file=fname) if helper != func_name else None
        if h_info:
            h_fname, h_params, h_body = h_info
            h_shop_tiers = shop_tiers or _extract_shop_tiers(h_body, source_key, artifact_map)
            hm = re.search(r'Rogue_CreateGenericVote\s*\(\s*([^,]+)\s*,\s*([^)]+)\)', h_body)
            if not hm:
                # 2-hop (e.g. Rogue_Encounter_ParadoxShop -> Rogue_Encounter_ParadoxShop_Internal -> StartShopVote)
                for call2 in re.finditer(r'\b([A-Za-z_][A-Za-z0-9_]*)\s*\(([^)]*)\)', h_body):
                    h2 = call2.group(1)
                    h2_info = _lookup_func(h2, prefer_file=h_fname) if h2 not in (func_name, helper) else None
                    if h2_info:
                        h2_fname, h2_params, h2_body = h2_info
                        hm2 = re.search(r'Rogue_CreateGenericVote\s*\(\s*([^,]+)\s*,\s*([^)]+)\)', h2_body)
                        if hm2:
                            cb_name = hm2.group(1).strip()
                            title_raw = _resolve_str_expr(hm2.group(2)) or hm2.group(2).strip().strip('"')
                            if func_name == "Rogue_Encounter_ParadoxShop_Ruina":
                                cb_name = "Rogue_Vote_Shop2Encounter_Ruina"
                                title_raw = "Shop Encounter Title Ruina"
                            vote_data = _parse_vote_body(
                                h2_body, cb_name, title_raw, source_key, artifact_map,
                                battle_ingots=battle_ingots, prefer_file=h2_fname, shop_tiers=h_shop_tiers,
                            )
                            # Filter ParadoxShop vs ParadoxShop_Ruina exclusive choices
                            if func_name == "Rogue_Encounter_ParadoxShop":
                                vote_data["choices"] = [
                                    c for c in vote_data["choices"]
                                    if c["raw_name"] not in ("Steal Ruinian", "Ruinian Shop Help Out")
                                ]
                            elif func_name == "Rogue_Encounter_ParadoxShop_Ruina":
                                normal_choices = [
                                    c for c in vote_data["choices"]
                                    if c["raw_name"] != "Steal Grigori"
                                ]
                                evil_choices = [
                                    c for c in vote_data["choices"]
                                    if c["raw_name"] in ("Better save up now", "Ruinian Shop Help Out")
                                ]
                                thief_disp = util.get_key("Mark of a Thief", silent=True)
                                return {
                                    "source_file": h2_fname,
                                    "title": "",
                                    "raw_title": "",
                                    "choices": [],
                                    "variants": [
                                        {
                                            "condition": util.ui("ENC_COND_NO_ARTIFACT", artifact=thief_disp),
                                            "lore": util.get_key("Shop Encounter Title Ruina", silent=True),
                                            "raw_lore": "Shop Encounter Title Ruina",
                                            "choices": normal_choices,
                                        },
                                        {
                                            "condition": util.ui("ENC_COND_HAS_ARTIFACT", artifact=thief_disp),
                                            "lore": util.get_key("Shop Encounter Title Ruina Evil", silent=True),
                                            "raw_lore": "Shop Encounter Title Ruina Evil",
                                            "choices": evil_choices,
                                        },
                                    ],
                                }
                            return {"source_file": h2_fname, **vote_data}
                continue

            # Map positional string arguments to helper parameter names
            env: dict[str, str] = {}
            call_args = _split_top_level_args(call_m.group(2))
            param_list = [p.strip().split()[-1].replace("[]", "") for p in h_params.split(",") if p.strip()]
            for pname, aval in zip(param_list, call_args):
                res = _resolve_str_expr(aval)
                if res is not None:
                    env[pname] = res

            cb_name = hm.group(1).strip()
            title_raw = _resolve_str_expr(hm.group(2), env) or hm.group(2).strip().strip('"')
            vote_data = _parse_vote_body(
                h_body, cb_name, title_raw, source_key, artifact_map,
                env=env, battle_ingots=battle_ingots, prefer_file=h_fname, shop_tiers=h_shop_tiers,
            )
            return {"source_file": h_fname, **vote_data}

    return None


def _collect_map_encounters() -> tuple[list[dict[str, Any]], dict[str, dict[str, dict[str, Any]]]]:
    """Scan all Rogue and Construction 2 map configs for func_start stages and artifact/curse tables."""
    # Map configs -> (source_key, source_label, map_name, entries)
    entries: list[dict[str, Any]] = []
    artifacts_by_source: dict[str, dict[str, dict[str, Any]]] = defaultdict(dict)

    for fname in sorted(os.listdir(MAPS_DIR)):
        if not fname.endswith(".cfg"):
            continue
        path = os.path.join(MAPS_DIR, fname)
        raw_cfg = util.read(path)
        if '"func_start"' not in raw_cfg:
            continue
        data = vdf.loads(raw_cfg)
        map_slug = fname.replace(".cfg", "")

        if "Rogue" in data:
            rdata = data["Rogue"]
            rogue_num = int(rdata["Rogue"]["roguestyle"]) + 1
            source_key = f"Rogue {rogue_num}"
            source_label = (
                f"{util.ui('NAV_ROGUE').replace('ZR: ', '')} {rogue_num}"
                if util.CURRENT_LANG != "en"
                else source_key
            )

            # Index artifacts & curses for this mode
            for art_name, art_data in rdata["Rogue"].get("Artifacts", {}).items():
                is_hidden = isinstance(art_data, dict) and art_data.get("hidden") == "1"
                sc = int(art_data["shopcost"]) if isinstance(art_data, dict) and str(art_data.get("shopcost", "")).isdigit() else None
                dc = int(art_data["dropchance"]) if isinstance(art_data, dict) and str(art_data.get("dropchance", "")).isdigit() else None
                artifacts_by_source[source_key][art_name] = {
                    "id": None if is_hidden else util.id_from_str(art_name + source_key),
                    "is_curse": False,
                    "shopcost": sc,
                    "dropchance": dc,
                }
            for curse_name in rdata["Rogue"].get("Curses", {}).keys():
                artifacts_by_source[source_key][curse_name] = {
                    "id": None,
                    "is_curse": True,
                }

            for floor_idx, (floor_raw, floor_data) in enumerate(rdata["Rogue"]["Floors"].items(), start=1):
                floor_disp = util.get_key(floor_raw, silent=True)
                for section_key in ("Stages", "Final"):
                    for stage_raw, sdata in floor_data.get(section_key, {}).items():
                        func_start = sdata.get("func_start", "").strip()
                        if not func_start or func_start in NON_CHOICE_FUNCS:
                            continue
                        entries.append({
                            "source_key": source_key,
                            "source_label": source_label,
                            "map_slug": map_slug,
                            "floor_num": floor_idx,
                            "floor_name": floor_disp,
                            "section": section_key,
                            "stage_raw": stage_raw,
                            "stage_name": util.get_key(stage_raw, silent=True),
                            "stage_desc": util.get_key(f"{stage_raw} Desc", silent=True, empty_on_fail=True),
                            "func_start": func_start,
                            "wave": sdata.get("wave", ""),
                            "wave_link": (
                                f"waveset_viewer{util.FILEEND}?w={util.rogue_stage_link(f'maps/{fname}', floor_raw, stage_raw)}"
                                if "wave" in sdata
                                else ""
                            ),
                            "key": util.get_key(sdata["key"], silent=True) if sdata.get("key") else "",
                            "key_inverse": sdata.get("keyinverse") == "1",
                        })

        elif "Construction" in data and "Dungeon" in data["Construction"]:
            cdata = data["Construction"]
            source_key = "Construction 2"
            source_label = (
                f"{util.ui('NAV_CONSTRUCTION').replace('ZR: ', '')} 2"
                if util.CURRENT_LANG != "en"
                else source_key
            )
            for art_name, art_data in cdata["Dungeon"].get("Artifacts", {}).items():
                is_hidden = isinstance(art_data, dict) and art_data.get("hidden") == "1"
                sc = int(art_data["shopcost"]) if isinstance(art_data, dict) and str(art_data.get("shopcost", "")).isdigit() else None
                dc = int(art_data["dropchance"]) if isinstance(art_data, dict) and str(art_data.get("dropchance", "")).isdigit() else None
                artifacts_by_source[source_key][art_name] = {
                    "id": None if is_hidden else util.id_from_str(art_name + source_key),
                    "is_curse": False,
                    "shopcost": sc,
                    "dropchance": dc,
                }
            for room_raw, rdata in cdata["Dungeon"].get("Rooms", {}).items():
                if not isinstance(rdata, dict):
                    continue
                func_start = rdata.get("func_start", "").strip()
                if not func_start or func_start in NON_CHOICE_FUNCS:
                    continue
                entries.append({
                    "source_key": source_key,
                    "source_label": source_label,
                    "map_slug": map_slug,
                    "floor_num": 0,
                    "floor_name": util.ui("ENC_DUNGEON_ROOM"),
                    "section": "Rooms",
                    "stage_raw": room_raw,
                    "stage_name": util.get_key(room_raw, silent=True),
                    "stage_desc": util.get_key(f"{room_raw} Desc", silent=True, empty_on_fail=True),
                    "func_start": func_start,
                    "wave": "",
                    "wave_link": "",
                    "key": util.get_key(rdata["key"], silent=True) if rdata.get("key") else "",
                    "key_inverse": rdata.get("keyinverse") == "1",
                })

    return entries, artifacts_by_source


def get_encounter_id(source_key: str, func_name: str) -> str | None:
    if func_name in NON_CHOICE_FUNCS:
        return None
    return util.id_from_str(f"{source_key}::{func_name}")


def build():
    _load_sp_files()
    _load_append_translations()
    ENCOUNTER_ID_MAP.clear()
    raw_entries, artifacts_by_source = _collect_map_encounters()

    # Group occurrences by (source_key, func_start)
    grouped: dict[tuple[str, str], list[dict[str, Any]]] = defaultdict(list)
    order: list[tuple[str, str]] = []
    for e in raw_entries:
        k = (e["source_key"], e["func_start"])
        if k not in grouped:
            order.append(k)
        grouped[k].append(e)

    # Sort by source_key order (Rogue 1, Rogue 2, Rogue 3, Construction 2), then min floor_num
    source_rank = {"Rogue 1": 1, "Rogue 2": 2, "Rogue 3": 3, "Construction 2": 4}
    order.sort(key=lambda k: (source_rank.get(k[0], 99), min(x["floor_num"] for x in grouped[k])))

    encounters_out: list[dict[str, Any]] = []
    for source_key, func_name in order:
        occs = grouped[(source_key, func_name)]
        art_map = artifacts_by_source[source_key]
        parsed = _parse_encounter_function(func_name, source_key, art_map)
        if not parsed or (not parsed["choices"] and not parsed.get("variants")):
            continue

        enc_id = util.id_from_str(f"{source_key}::{func_name}")
        ENCOUNTER_ID_MAP[(source_key, func_name)] = enc_id

        first = occs[0]
        # Deduplicate locations
        seen_locs: set[tuple[int, str, str]] = set()
        locations: list[dict[str, Any]] = []
        for o in occs:
            lk = (o["floor_num"], o["stage_raw"], o["wave_link"])
            if lk in seen_locs:
                continue
            seen_locs.add(lk)
            locations.append({
                "floor_num": o["floor_num"],
                "floor_name": o["floor_name"],
                "stage_name": o["stage_name"],
                "stage_raw": o["stage_raw"],
                "section": o["section"],
                "wave_link": o["wave_link"],
                "key": o["key"],
                "key_inverse": o["key_inverse"],
            })

        # Primary display name: if all occurrences share a stage_name, use it; otherwise use func-based / first stage
        unique_stage_names = list(dict.fromkeys(o["stage_name"] for o in occs))
        unique_stage_raw = list(dict.fromkeys(o["stage_raw"] for o in occs))
        display_name = unique_stage_names[0] if len(unique_stage_names) == 1 else " / ".join(unique_stage_names[:3])
        raw_name = unique_stage_raw[0] if len(unique_stage_raw) == 1 else " / ".join(unique_stage_raw[:3])

        encounters_out.append({
            "id": enc_id,
            "func": func_name,
            "source_file": parsed["source_file"],
            "name": display_name,
            "raw_name": raw_name,
            "stage_desc": first["stage_desc"],
            "from_key": source_key,
            "from": first["source_label"],
            "map_slug": first["map_slug"],
            "lore": parsed["title"],
            "raw_lore": parsed["raw_title"],
            "locations": locations,
            "choices": parsed["choices"],
            "variants": parsed.get("variants", []),
        })

    out = util.out_dir()
    util.write(f"{out}/data/encounters.json", json.dumps(encounters_out, indent=2, ensure_ascii=False))
    util.log(f"[encounters:{util.CURRENT_LANG}] Parsed {len(encounters_out)} encounters")
