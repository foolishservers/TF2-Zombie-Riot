import hashlib
import os
import datetime
import json
import vtf2img
from collections import defaultdict
from re import sub
from typing import Any
from ruamel.yaml import YAML
from dotenv import load_dotenv
from functools import lru_cache
type TypeSourceObject = list[list[int] | str | int ]

# https://stackoverflow.com/questions/3768895/how-to-make-a-class-json-serializable
# Allow classes to define __json__ to be JSON serializable
from json import JSONEncoder # noqa: E402
def wrapped_default(self, obj): # type: ignore[all]
    return getattr(obj.__class__, "__json__", wrapped_default.default)(obj) # type: ignore[all]
wrapped_default.default = JSONEncoder().default # type: ignore[all]
JSONEncoder.original_default = JSONEncoder.default # type: ignore[all]
JSONEncoder.default = wrapped_default # type: ignore[all]

# --------------------------- ENV ---------------------------
load_dotenv()

DEBUG = [x.lower() for x in os.environ["DEBUG"].split(",")] if "DEBUG" in os.environ else []
WAVESETS_FILESCOPE = [x.lower() for x in os.environ["FILESCOPE"].split(",")] if "FILESCOPE" in os.environ else []
WAVESETS_TYPESCOPE = [x.title() for x in os.environ["TYPESCOPE"].split(",")] if "TYPESCOPE" in os.environ else ["Setup", "Custom", "Rogue", "Betting", "Construction"]
FILEEND = ".html" if "LOCAL" in os.environ else ""
HOSTNAME = "https://foolishservers.github.io/TF2-Zombie-Riot/" if "HOSTNAME" not in os.environ else os.environ["HOSTNAME"]
REPO_URL = "https://github.com/foolishservers/TF2-Zombie-Riot"
PROJECT_URL = "https://github.com/foolishservers/TF2-Zombie-Riot/tree/wiki_gen"
SUPPORTED_LANGUAGES = ["en", "ko"]
LANGUAGES = [x.lower().strip() for x in os.environ["LANGS"].split(",") if x.lower().strip() in SUPPORTED_LANGUAGES] if "LANGS" in os.environ else SUPPORTED_LANGUAGES.copy()
CURRENT_LANG = "en"

print("DEBUG",DEBUG)
print("wavesets:FILESCOPE",WAVESETS_FILESCOPE)
print("wavesets:TYPESCOPE",WAVESETS_TYPESCOPE)
print("LANGUAGES",LANGUAGES)

def set_lang(lang: str):
    global CURRENT_LANG
    CURRENT_LANG = lang

def out_dir(lang: str | None = None) -> str:
    target = lang or CURRENT_LANG
    return "gh-pages" if target == "en" else f"gh-pages/{target}"

def asset_prefix(lang: str | None = None) -> str:
    target = lang or CURRENT_LANG
    return "" if target == "en" else "../"

# --------------------------- UTILITY ---------------------------

def music_modal(wave_entry_data: str | dict[str,str]) -> dict[str,str|bool] | None:
    """
    Turn config data into music modal data.
    """
    if type(wave_entry_data) is str:
        music_filename = wave_entry_data.replace("#","")
        title = music_filename
        artist = "?"
        try:
            int(wave_entry_data)
            return None # skip if not actual music entry e.g. "music_outro_duration"	"65"
        except ValueError:
            pass
    else:
        wave_entry_data = defaultdict(str,wave_entry_data)

        title = wave_entry_data["file"].replace("#","")
        if wave_entry_data["name"] != "":
            title = wave_entry_data["name"]

        artist = ""
        if wave_entry_data["author"] != "":
            artist = wave_entry_data["author"]

        music_filename = wave_entry_data["file"].replace("#","")

    file = f"https://raw.githubusercontent.com/foolishservers/TF2-Zombie-Riot/refs/heads/master/sound/{music_filename}"
    filepath = f"./TF2-Zombie-Riot/sound/{music_filename}"
    file_exists = os.path.isfile(filepath)
    return {
        "type": "music",
        "musicpre": "",
        "musictitle": title,
        "musicartist": artist,
        "filepath": file,
        "filename": music_filename,
        "file_exists": file_exists,
    }

def musicmodal_to_html(modal: dict[str,str]) -> str:
    """
    Turn music modal data into HTML.
    """
    context=modal.copy()
    file_exists = context.pop("file_exists")
    # only display morecolors in frontend. audioplayer.js removes morecolors formatting so it should be fine to leave it in element data components
    context["d_title"] = apply_morecolors(context["musictitle"])
    context["d_artist"] = apply_morecolors(context["musicartist"])
    return render_template(f"templates/music/music_modal{"_missing"*int(not file_exists)}.html", context)

def cfgtoint(val: str, default: int=0) -> int:
    """
    Turn a config value into an int, returns default on fail.
    ```
    npc_hp = cfgtoint(defaultdict(str, entry_data)["hp"])
    ' ' -> [default]
    '200' -> 200
    ```
    """
    try:
        return int(val)
    except ValueError:
        return default


def cfgtofloat(val: str, default: float=0.0) -> float:
    """
    Turn a config value into an float, returns default on fail.
    ```
    npc_delay = cfgtoint(entry)
    'music_setup' -> [default]
    '1.0' -> 1.0
    ```
    """
    try:
        return float(val)
    except ValueError:
        return default


def id_from_str(string: str, hexdigest: int=2) -> str:
    # https://stackoverflow.com/questions/49808639/generate-a-variable-length-hash
    """
    Generate a length 4 hash given a string.
    """
    return hashlib.shake_256(string.encode("utf-8")).hexdigest(hexdigest)


def html_img(url: str, src: TypeSourceObject = ("?",-1)) -> str:
    """
    -> <img src="{url}"/>
    """
    return f'<img src="{url}"/>'


def vtftoimg(vtf_path: str, png_path: str) -> str:
    """
    Converts `vtf` format to `png` format.
    -> <img src="{url}" alt="{alt}"/>
    """
    if not os.path.isfile("gh-pages/"+png_path): # if file already made
        os.makedirs(os.path.dirname("gh-pages/"+png_path), exist_ok=True)
        vtf2img.Parser(vtf_path).get_image().save("gh-pages/"+png_path) 
    return f"{asset_prefix() or './'}{png_path}"


def normalize_whitespace(string: str) -> str:
    return " ".join(string.split())


def absolute_link(filename: str, waveset: str) -> str:
    """
    Generates a name for a filename+waveset.
    absolute_link(".../classic.cfg", "Blitzkrieg's Army") -> "classic_blitzkriegsarmy"
    """
    return f"{filename.split("/")[-1].replace(".cfg","")}{"_"*int(waveset!="")}{to_section_link(waveset)}"


def rogue_stage_link(filename: str, floor_raw: str, stage_raw: str) -> str:
    """
    Generates a unique waveset slug for a Rogue floor+stage, preserving '!' and '?'
    markers that distinguish difficulty/variant stages with otherwise identical names.
    """
    base = absolute_link(filename, floor_raw + stage_raw)
    punct = "".join("x" if ch == "!" else "q" for ch in stage_raw if ch in ("!", "?"))
    return f"{base}_{punct}" if punct else base


def format_num(num: str) -> str:
    """
    "100000000" -> 100.000.000
    "2ß00" -> f"<span style="color:red;">2ß00</span>"
    """
    try:
        return format(int(num), ",").replace(",", ".")
    except ValueError:
        # raise ValueError(f"Invalid input '{num}'!")
        log(f"[format_num] Invalid input '{num}'!", "FAIL")
        return f"<span style=\"color:red;\">{num}</span>"


def to_section_link(string: str) -> str:
    """
    Removes everything outside of A-Z a-z 0-9
    "Blitzkrieg's Army" -> "blitzkriegsarmy"
    """
    return sub(r'[^a-z0-9]', '', string.lower())


def remove_multiline_comments(code: str, newline:bool=False) -> str:
    """
    Fixes the script interpreting the comment in npc_headcrabzombie.sp as actual data.
    (removes lines from /* to */)
    """
    new_str = ""
    reading_comment = False
    for line in code.splitlines():
        if line == "/*":
            reading_comment=True
        if line == "*/":
            reading_comment=False
        if not reading_comment:
            new_str += line
            if newline:
                new_str += "\n"
    return new_str


def is_float(string: str) -> bool:
    try:
        float(string)
        return True
    except ValueError:
        return False


def as_duration(seconds: int) -> str:
    """
    30s -> "30s"
    60s -> "1m"
    90s -> "1m 30s"
    """
    m, s = divmod(seconds, 60)
    dm = "" if m == 0 else f"{m}m "
    ds = "" if s == 0 else f"{s}s "
    return f'{dm}{ds}'


def fill_template(template: str, context: dict[str,str]) -> str:
    """
    Replaces each context:key with its equivalent context:value in a template.
    For example:
    template = "Hello, name!"
    context = {"name": "Foobar"}
    -> "Hello, Foobar!"
    """
    for k,v in context.items():
        try:
            template=template.replace(k,v)
        except TypeError:
            log("[fill_template] Wrong key or value type!","FAIL")
            print("Key",k,type(k))
            print("Value",v,type(v))
            exit()
    return template

def abslink_to_display(abslink: str, name: str) -> str:
    if abslink.startswith("classic_"):
        return f"{ui('NAV_SURVIVAL')}|{name}"
    if abslink.startswith("fastmode_"):
        return f"{ui('NAV_RAIDRUSH')}|{name}"
    if not (abslink.startswith("zr_deepforest") \
            or abslink.startswith("zr_integratedstrategies") \
            or abslink.startswith("zr_rift_between_fates") \
            or abslink.startswith("zr_holdout") \
            or abslink.startswith("zr_const")): # const 1&2
        return f"{ui('NAV_SPECIAL_MAPS')}|{name}"
    return name

# --------------------------- LOGGING ---------------------------
bcolors = {
    "HEADER": '\033[95m',
    "OKBLUE": '\033[94m',
    "OKCYAN": '\033[96m',
    "OKGREEN": '\033[92m',
    "WARNING": '\033[93m',
    "FAIL": '\033[91m',
    "ENDC": '\033[0m',
    "BOLD": '\033[1m',
    "UNDERLINE": '\033[4m',
    "FAINT": '\033[2m',
}


"""pcolors = {
    "HEADER": (255,255,255),
    "OKBLUE": (12,109,240),
    "OKCYAN": (12,240,196),
    "OKGREEN": (53,240,12),
    "WARNING": (239,203,12),
    "FAIL": (255,0,0),
    "BOLD": (230,230,230),
    "UNDERLINE": (200,200,200)
}"""


def debug(string:str, category:str, color:str="OKGREEN"):
    """
    Logs on the condition that category is included in the DEBUG envvar.

    Categories: npcs, wavesets, weaponpap, weaponicon
    Colors: HEADER, OKBLUE, OKCYAN, OKGREEN, WARNING, FAIL, BOLD, UNDERLINE, FAINT
    """
    if category in DEBUG:
        log(string,color)


LOGS = ""
def log(message:str, color:str="OKGREEN"):
    """
    Log a message.
    Colors: HEADER, OKBLUE, OKCYAN, OKGREEN, WARNING, FAIL, BOLD, UNDERLINE, FAINT
    """
    global LOGS
    time = f"[{datetime.datetime.now().strftime('%H:%M:%S')}] "
    pre = "[INFO] "
    if color == "WARNING":
        pre="[WARN] "
    elif color == "FAIL":
        pre="[ERR] "
    elif "OK" in color:
        pre="[LOG] "
    print(bcolors["FAINT"] + time + bcolors["ENDC"] + bcolors[color] + pre + message.replace("\n","\\n") + bcolors["ENDC"])


# --------------------------- CORE ---------------------------
@lru_cache
def read(filename:str) -> str:
    """Read ./filename (handles UTF-8 with or without BOM)"""
    with open(filename, 'r', encoding="utf-8-sig") as f:
        return f.read()

@lru_cache
def readlines(filename:str) -> str:
    """Read ./filename (readlines method)"""
    with open(filename, 'r', encoding="utf-8-sig") as f:
        return "".join(f.readlines())


def write(filename:str, val:str):
    """Write val to ./filename"""
    os.makedirs(os.path.dirname(filename) or ".", exist_ok=True)
    with open(filename, 'w+', encoding="utf-8") as f:
        f.write(val)
    
yaml=YAML(typ='safe')
def load_yaml(filename: str) -> dict[Any, Any] | list[Any]:
    with open(filename, 'r', encoding="utf-8") as file:
        return yaml.load(file)

# --------------------------- PHRASES & UI I18N ---------------------------

RAW_PHRASE: dict[str,list[str]] = {}
PHRASES: list[Any] = []

PHRASES_FILES = load_yaml("./config/phrases.yml")
UI_PHRASES: dict[str, dict[str, str]] = load_yaml("./config/ui.yml") # type: ignore[assignment]

LANG_SWITCHER_HTML = (
    '<div class="lang_switcher">'
    '<a href="#" data-lang-switch="en" class="lang_btn">EN</a>'
    '<span class="lang_sep">|</span>'
    '<a href="#" data-lang-switch="ko" class="lang_btn">한국어</a>'
    '</div>'
)

def ui(ui_key: str, /, _lang: str | None = None, **kwargs: Any) -> str:
    """Look up site UI string in CURRENT_LANG with fallback to English."""
    target = _lang or CURRENT_LANG
    entry = UI_PHRASES.get(ui_key)
    if entry is None:
        return ui_key
    val = entry.get(target) or entry.get("en") or ui_key
    if kwargs:
        return val.format(**kwargs)
    return val

def render_template(template_path: str, context: dict[str, str] | None = None) -> str:
    """Render HTML template with language tokens, UI strings, and context values."""
    tpl = read(template_path)
    tpl = tpl.replace("__LANG__", CURRENT_LANG)
    tpl = tpl.replace("__ASSET_PREFIX__", asset_prefix())
    tpl = tpl.replace("__LANG_SWITCHER__", LANG_SWITCHER_HTML)
    for ui_key in UI_PHRASES.keys():
        token = f"__UI_{ui_key}__"
        if token in tpl:
            tpl = tpl.replace(token, ui(ui_key))
    if context:
        tpl = fill_template(tpl, context)
    if FILEEND == "":
        tpl = sub(r'(href="[^"?#]+)\.html', r'\1', tpl)
    return tpl

def get_key(key: str, silent: bool = False, empty_on_fail: bool = False, lang: str | None = None) -> str:
    """
    Find specified key in any loaded phrase file. (phrase.py)
    Falls back to 'en' when target language translation is missing.
    silent: suppress warning of missing keys
    empty_on_fail: return empty string if key not found, else return key itself 
    """
    if key == "":
        return ""
    target_lang = lang or CURRENT_LANG
    silent = silent or "decompile" in DEBUG
    # First try requested language across all phrase files
    for phrase in PHRASES:
        if key in phrase:
            entry = phrase[key]
            if target_lang in entry and entry[target_lang] != "":
                return entry[target_lang]
    # Fallback to English if requested language was not found
    if target_lang != "en":
        for phrase in PHRASES:
            if key in phrase:
                entry = phrase[key]
                if "en" in entry and entry["en"] != "":
                    return entry["en"]
    if not silent and target_lang == "en":
        log(f"'{key}' has no english translation!", "WARNING")
    if empty_on_fail:
        return ""
    else:
        return key

# --------------------------- MORECOLORS SUPPORT ---------------------------

_mc_path = "gh-pages/static/data/morecolors.json" if os.path.isfile("gh-pages/static/data/morecolors.json") else "docs/static/data/morecolors.json"
MORECOLORS_JSON = json.loads(read(_mc_path))

def apply_morecolors(string:str):
    """
    Applies CSS MoreColors classes to a given string.
    e.g. {white}foobar -> <span class="mc_white">foobar</span>
    """
    new=f"<span>{normalize_whitespace(string)}</span>"
    for colorname in MORECOLORS_JSON.keys():
        new=new.replace(f"{{{colorname}}}", f'</span><span class="mc_{colorname}">')
    new=new.replace("<span></span>","") # remove empty divs
    return new

def remove_morecolors(string:str):
    for colorname in MORECOLORS_JSON.keys():
        string = string.replace(f"{{{colorname}}}","")
    return string

def divfornewline(string:str):
    """
    Separates strings into divs by line.
    NOTE: Doesn't take \\\\n
    """
    return f"<div>{"</div><div>".join(string.splitlines())}</div>"


# --------------------------- EMBEDS ---------------------------
# https://docs.discord.com/developers/link-previews/component-embeds
# Used in: embeds.py, wavesets.py (main page)

def embed_url(url: str, label: str = "", hostname: str | None = None) -> dict[str, Any]:
    """
    Returns a Discord component embed for a button. HOSTNAME is prepended to the url.
    """
    base = hostname if hostname is not None else (HOSTNAME.rstrip("/") + "/")
    return {
        "type": 2,
        "style": 5,
        "url": f"{base}{url}",
        "label": label,
    }
