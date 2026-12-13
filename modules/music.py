import util
import json

def build():
    out = util.out_dir()
    util.log(f"[{util.CURRENT_LANG}] Converting music_by_title.json to a list...")
    music_by_title = json.loads(util.read(f"{out}/data/music_by_title.json"))
    music_list_html = ""
    music_idx = 0
    for _, modal in sorted(music_by_title.items()):
        modal["musictitle"] = modal["musictitle"].replace("zombiesurvival/","")
        if modal["file_exists"] and "intro" not in modal["filepath"]:
            modal['audio"'] = f'audio" id="{music_idx}"' # class="audio" => class="audio" id="<int>"
            modal["musictitle"] = modal["musictitle"].replace("'","&apos;").replace(" | ","")
            modal["musicartist"] = modal["musicartist"].replace("'","&apos;")
            music_idx += 1
            music_list_html += util.musicmodal_to_html(modal)

    context = {
        "musicdata": music_list_html
    }
    util.write(f"{out}/music_list.html", util.render_template("templates/music/music_list.html", context))
