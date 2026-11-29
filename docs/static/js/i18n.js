/* Shared i18n, language switcher, and Unicode search config */
const CURRENT_LANG = document.documentElement.lang || "en";
const ASSET_PREFIX = CURRENT_LANG === "en" ? "" : "../";
const LANG_STORAGE_KEY = "zr_wiki_lang";

const UFUZZY_OPTS = {
    unicode: true,
    interSplit: "[^\\p{L}\\d']+",
    intraSplit: "\\p{Ll}\\p{Lu}",
    interBound: "[^\\p{L}\\d]",
    intraBound: "\\p{L}\\d|\\d\\p{L}|\\p{Ll}\\p{Lu}",
    intraChars: "[\\p{L}\\d']",
    intraContr: "'\\p{L}{1,2}\\b"
};

const I18N_STRINGS = {
    en: {
        faction: "Faction: {val}",
        archetype: "Archetype: {val}",
        hidden: "Hidden",
        hidden_items: "Hidden items",
        click_to_view: "Click to view {name}",
        obtained_in: "Obtained in: {name}",
        how_to_obtain: "How to obtain:",
        click_to_waveset: "Click to go to waveset",
        click_to_item: "Click to go to {type}",
        click_to_effect: "Click to go to effect",
        click_to_artifact: "Click to go to artifact",
        link_copied: "Link copied!",
        multi_items: "Found multiple item matches!",
        item_not_found: "Item not found!",
        subweapon_not_found: "Subweapon not found!",
        multi_effects: "Found multiple status effect matches!",
        effect_not_found: "Status effect not found!",
        multi_artifacts: "Found multiple artifact matches!",
        artifact_not_found: "Artifact not found!",
        npcs_by: "NPCs by: %s",
        format_by: "Format by: %s",
        raidboss_by: "Raidboss by: %s",
        item_on_win: "Item on win: %s",
        hired_by: "Hired by: %m",
        site_title_prefix: "ZR Encyclopedia - ",
        support: "SUPPORT",
        required_item: "Required item: {item}",
        parent_pts: "PARENT {pts}",
        cost_pts: "COST {pts}",
        from_source: "From {src}",
        cost_triangle: "Cost △ {cost}",
        dropchance: "Dropchance {chance}",
        all: "All",
        src_rogue_1: "Rogue 1",
        src_rogue_2: "Rogue 2",
        src_rogue_3: "Rogue 3",
        src_const_1: "Construction 1",
        src_const_2: "Construction 2"
    },
    ko: {
        faction: "진영: {val}",
        archetype: "역할군: {val}",
        hidden: "숨김",
        hidden_items: "숨겨진 아이템",
        click_to_view: "클릭하여 {name} 보기",
        obtained_in: "획득처: {name}",
        how_to_obtain: "획득 방법:",
        click_to_waveset: "클릭하여 웨이브셋으로 이동",
        click_to_item: "클릭하여 이동 ({type})",
        click_to_effect: "클릭하여 상태 효과로 이동",
        click_to_artifact: "클릭하여 유물로 이동",
        link_copied: "링크 복사됨!",
        multi_items: "일치하는 아이템이 여러 개 있습니다!",
        item_not_found: "아이템을 찾을 수 없습니다!",
        subweapon_not_found: "하위 무기를 찾을 수 없습니다!",
        multi_effects: "일치하는 상태 효과가 여러 개 있습니다!",
        effect_not_found: "상태 효과를 찾을 수 없습니다!",
        multi_artifacts: "일치하는 유물이 여러 개 있습니다!",
        artifact_not_found: "유물을 찾을 수 없습니다!",
        npcs_by: "NPC 제작: %s",
        format_by: "웨이브 구성: %s",
        raidboss_by: "레이드보스 제작: %s",
        item_on_win: "승리 보상 아이템: %s",
        hired_by: "고용주: %m",
        site_title_prefix: "ZR 백과사전 - ",
        support: "지원군",
        required_item: "필요 아이템: {item}",
        parent_pts: "선행 {pts}",
        cost_pts: "비용 {pts}",
        from_source: "출처: {src}",
        cost_triangle: "비용 △ {cost}",
        dropchance: "드롭 확률 {chance}",
        all: "전체",
        src_rogue_1: "로그 1",
        src_rogue_2: "로그 2",
        src_rogue_3: "로그 3",
        src_const_1: "컨스트럭션 1",
        src_const_2: "컨스트럭션 2"
    }
};

function t(key, params = {}) {
    const dict = I18N_STRINGS[CURRENT_LANG] || I18N_STRINGS.en;
    let str = dict[key] !== undefined ? dict[key] : (I18N_STRINGS.en[key] || key);
    for (const [k, v] of Object.entries(params)) {
        str = str.replaceAll(`{${k}}`, v);
    }
    return str;
}

function get_lang_url(targetLang) {
    const parts = window.location.pathname.split("/");
    const fileName = parts[parts.length - 1] || "index.html";
    const suffix = `${window.location.search}${window.location.hash}`;
    if (targetLang === CURRENT_LANG) {
        return `${fileName}${suffix}`;
    }
    if (CURRENT_LANG === "en") {
        return `${targetLang}/${fileName}${suffix}`;
    }
    if (targetLang === "en") {
        return `../${fileName}${suffix}`;
    }
    return `../${targetLang}/${fileName}${suffix}`;
}

(function init_lang_preference() {
    try {
        const params = new URLSearchParams(window.location.search);
        if (params.get("noredirect") === "1") return;
        const saved = localStorage.getItem(LANG_STORAGE_KEY);
        if ((saved === "en" || saved === "ko") && saved !== CURRENT_LANG) {
            window.location.replace(get_lang_url(saved));
        }
    } catch (_) {
        // Ignore storage errors in restricted browsing contexts
    }
})();

document.addEventListener("DOMContentLoaded", () => {
    document.querySelectorAll("[data-lang-switch]").forEach((el) => {
        const targetLang = el.getAttribute("data-lang-switch");
        el.setAttribute("href", get_lang_url(targetLang));
        if (targetLang === CURRENT_LANG) {
            el.classList.add("active");
        }
        el.addEventListener("click", () => {
            try {
                localStorage.setItem(LANG_STORAGE_KEY, targetLang);
            } catch (_) {}
            el.setAttribute("href", get_lang_url(targetLang));
        });
    });
});
