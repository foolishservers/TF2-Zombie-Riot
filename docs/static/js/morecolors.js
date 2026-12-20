let MORECOLORS_JSON = {}
let MORECOLORS_LOADED = false;
async function init_morecolors() {
    const prefix = typeof ASSET_PREFIX !== "undefined" ? ASSET_PREFIX : "";
    try {
        const response = await fetch(`${prefix}static/data/morecolors.json`);
        if (!response.ok) {
            throw new Error(`[init_morecolors] Response status: ${response.status}`);
        }
        MORECOLORS_JSON = await response.json();
        MORECOLORS_LOADED = true;
    } catch (error) {
        console.error(`[init_morecolors] ${error.message}`);
    }
}
init_morecolors()

function _lookup_morecolor(tag) {
    if (!tag) return undefined;
    const key = tag.toLowerCase();
    return MORECOLORS_JSON[key];
}

function apply_morecolors(str_) {
    if (!str_ || !str_.includes("{")) return str_;
    let has_replaced = false;
    let rendered = str_.replace(/\{([a-zA-Z0-9_]+)\}/g, (match, tag) => {
        const key = tag.toLowerCase();
        if (MORECOLORS_JSON[key] !== undefined) {
            has_replaced = true;
            return `</span><span class="mc_${key}">`;
        }
        return match;
    });
    if (!has_replaced) return str_;
    return `<span>${rendered}</span>`.replaceAll("<span></span>", "");
}

function remove_morecolors(str_) {
    if (!str_ || !str_.includes("{")) return str_;
    return str_.replace(/\{([a-zA-Z0-9_]+)\}/g, (match, tag) => {
        return _lookup_morecolor(tag) !== undefined ? "" : match;
    });
}

function parse_morecolors_segments(str_, default_color = "#ccc8c1") {
    if (!str_) return [];
    const segments = [];
    const regex = /\{([a-zA-Z0-9_]+)\}/g;
    let current_color = default_color;
    let last_idx = 0;
    let match;
    while ((match = regex.exec(str_)) !== null) {
        const hex = _lookup_morecolor(match[1]);
        if (hex !== undefined) {
            if (match.index > last_idx) {
                segments.push({ text: str_.slice(last_idx, match.index), color: current_color });
            }
            current_color = match[1].toLowerCase() === "default" ? default_color : hex;
            last_idx = regex.lastIndex;
        }
    }
    if (last_idx < str_.length) {
        segments.push({ text: str_.slice(last_idx), color: current_color });
    }
    return segments;
}
