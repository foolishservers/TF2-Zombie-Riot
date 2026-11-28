import os
import util
import vdf
from requests.structures import CaseInsensitiveDict

_LOADED = False

def _load_vdf_phrases(filepath: str) -> CaseInsensitiveDict:
    raw = util.read(filepath)
    parsed = CaseInsensitiveDict(vdf.loads(raw))
    phrases_block = parsed.get("Phrases", {})
    result = CaseInsensitiveDict()
    for key, lang_dict in phrases_block.items():
        if isinstance(lang_dict, dict):
            result[key] = CaseInsensitiveDict(lang_dict)
    return result

def load_phrases():
    global _LOADED
    if _LOADED:
        return
    _LOADED = True
    if "decompile" in util.DEBUG:
        util.log("DEBUG=decompile; Skipping phrase parsing!")
        return

    phrase_files = util.load_yaml("./config/phrases.yml")
    base_dir = "./TF2-Zombie-Riot/addons/sourcemod/translations"
    util.log("Parsing phrases...")
    for p in phrase_files:
        util.log(f"> {p}")
        main_path = f"{base_dir}/{p}"
        util.RAW_PHRASE[p] = util.read(main_path).splitlines()
        merged = _load_vdf_phrases(main_path)

        # Merge language-specific SourceMod subdirectory files (e.g. translations/ko/<file>)
        for lang in util.SUPPORTED_LANGUAGES:
            if lang == "en":
                continue
            lang_path = f"{base_dir}/{lang}/{p}"
            if os.path.isfile(lang_path):
                util.log(f"  + {lang}/{p}")
                lang_phrases = _load_vdf_phrases(lang_path)
                for k, lang_values in lang_phrases.items():
                    if k in merged:
                        merged[k].update(lang_values)
                    else:
                        merged[k] = lang_values

        util.PHRASES.append(merged)

def build():
    load_phrases()

load_phrases()
