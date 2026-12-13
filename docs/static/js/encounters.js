let encounter_data = [];
let encounter_by_contents = {};
let filter_from = null;
let filter_query = "";

const source_types = [
    { key: "All", label: t("all") },
    { key: "Rogue 1", label: t("src_rogue_1") },
    { key: "Rogue 2", label: t("src_rogue_2") },
    { key: "Rogue 3", label: t("src_rogue_3") },
    { key: "Construction 2", label: t("src_const_2") },
];

function create_el(tag, className = "", text = null) {
    const el = document.createElement(tag);
    if (className) el.className = className;
    if (text !== null) el.textContent = text;
    return el;
}

function render_morecolor_lines(container, text) {
    if (!text) return;
    text.split("\n").forEach((line) => {
        const div = document.createElement("div");
        div.innerHTML = apply_morecolors(line);
        container.appendChild(div);
    });
}

function render_effects_block(parent, block) {
    // Effects
    if (block.effects && block.effects.length > 0) {
        const effList = parent.appendChild(create_el("div", "enc_effects"));
        block.effects.forEach((eff) => {
            const row = effList.appendChild(create_el("div", `enc_effect enc_effect_${eff.type || "default"}`));
            const mainLine = row.appendChild(create_el("div"));

            if (eff.artifact && eff.artifact.artifact_id) {
                const prefix = eff.text.split(eff.artifact.name)[0] || "";
                const suffix = eff.text.slice(prefix.length + eff.artifact.name.length);
                if (prefix) mainLine.appendChild(document.createTextNode(prefix));
                const a = document.createElement("a");
                a.href = `artifacts${(location.protocol !== "https:" ? ".html" : "")}?id=${eff.artifact.artifact_id}`;
                a.textContent = eff.artifact.name;
                mainLine.appendChild(a);
                if (suffix) mainLine.appendChild(document.createTextNode(suffix));
            } else {
                mainLine.innerHTML = apply_morecolors(eff.text);
            }

            if (eff.artifact && eff.artifact.description) {
                const descEl = row.appendChild(create_el("div", "enc_artifact_desc"));
                render_morecolor_lines(descEl, eff.artifact.description);
            }

            if (eff.pool && eff.pool.length > 0) {
                const poolEl = row.appendChild(create_el("div", "enc_pool_list"));
                eff.pool.forEach((p) => {
                    if (p.artifact_id) {
                        const a = create_el("a", "enc_pool_item", p.name);
                        a.href = `artifacts${(location.protocol !== "https:" ? ".html" : "")}?id=${p.artifact_id}`;
                        poolEl.appendChild(a);
                    } else {
                        poolEl.appendChild(create_el("span", "enc_pool_item", p.name));
                    }
                });
            }
        });
    }

    // Outcome lore
    if (block.lore && block.lore.length > 0) {
        const loreBox = parent.appendChild(create_el("div", "enc_outcome_lore"));
        block.lore.forEach((l) => render_morecolor_lines(loreBox, l));
    }

    // Collapsible story / dialogue sequences
    if (block.stories && block.stories.length > 0) {
        const storyList = parent.appendChild(create_el("div", "enc_stories"));
        block.stories.forEach((st) => {
            const stDetails = storyList.appendChild(create_el("details", "enc_story"));
            const stSummary = stDetails.appendChild(create_el("summary", "enc_story_summary"));
            stSummary.appendChild(create_el("span", "enc_chevron", "▸"));
            stSummary.appendChild(create_el("span", "enc_story_title", st.title || ""));
            stSummary.appendChild(create_el("span", "secondary enc_variant_count", t("enc_story_lines", { n: (st.lines || []).length })));

            const stBody = stDetails.appendChild(create_el("div", "enc_story_body"));
            (st.lines || []).forEach((lineObj) => {
                const row = stBody.appendChild(create_el("div", "enc_story_line"));
                if (lineObj.condition) {
                    row.appendChild(create_el("span", "enc_cond_badge enc_story_cond", lineObj.condition));
                }
                const txt = row.appendChild(create_el("span"));
                txt.innerHTML = apply_morecolors(lineObj.text || "");
            });
        });
    }

    // Conditional / RNG branches
    if (block.branches && block.branches.length > 0) {
        const brList = parent.appendChild(create_el("div", "enc_branches"));
        block.branches.forEach((br) => {
            const brCard = brList.appendChild(create_el("div", "enc_branch"));
            if (br.condition) {
                brCard.appendChild(create_el("div", "enc_branch_header", br.condition));
            }
            render_effects_block(brCard, br);
        });
    }

    // Nested follow-up vote
    if (block.sub_vote && block.sub_vote.choices && block.sub_vote.choices.length > 0) {
        const subBox = parent.appendChild(create_el("div", "enc_sub_vote"));
        subBox.appendChild(create_el("div", "enc_sub_vote_label", t("enc_sub_choices")));
        if (block.sub_vote.title) {
            const subLore = subBox.appendChild(create_el("div", "enc_lore"));
            render_morecolor_lines(subLore, block.sub_vote.title);
        }
        const subChoices = subBox.appendChild(create_el("div", "enc_choices"));
        block.sub_vote.choices.forEach((sc) => subChoices.appendChild(render_choice(sc)));
    }
}

function render_choice(choice) {
    const details = create_el("details", "enc_choice");
    const summary = details.appendChild(create_el("summary", "enc_choice_summary"));
    summary.appendChild(create_el("span", "enc_chevron", "▸"));

    const head = summary.appendChild(create_el("div", "enc_choice_head"));
    const titleRow = head.appendChild(create_el("div", "enc_choice_title_row"));
    const nameEl = titleRow.appendChild(create_el("span", "enc_choice_name"));
    nameEl.innerHTML = apply_morecolors(choice.name);

    if (choice.condition) {
        titleRow.appendChild(create_el("span", "enc_cond_badge", choice.condition));
    }

    if (choice.desc) {
        const descEl = head.appendChild(create_el("div", "enc_choice_desc"));
        render_morecolor_lines(descEl, choice.desc);
    }

    const body = details.appendChild(create_el("div", "enc_choice_outcome"));
    const outcome = choice.outcome || {};
    const hasContent =
        (outcome.effects && outcome.effects.length > 0) ||
        (outcome.lore && outcome.lore.length > 0) ||
        (outcome.stories && outcome.stories.length > 0) ||
        (outcome.branches && outcome.branches.length > 0) ||
        (outcome.sub_vote && outcome.sub_vote.choices && outcome.sub_vote.choices.length > 0);

    if (hasContent) {
        render_effects_block(body, outcome);
    } else {
        body.appendChild(create_el("div", "secondary", t("enc_no_outcome")));
    }

    return details;
}

function render_encounter_card(enc) {
    const card = create_el("section", "enc_card");
    card.dataset.id = enc.id;

    // Header
    const header = card.appendChild(create_el("div", "enc_card_header"));
    const titleGroup = header.appendChild(create_el("div", "enc_card_title_group"));
    titleGroup.appendChild(create_el("h2", "enc_card_title", enc.name));

    const modeLink = create_el("a", "enc_badge enc_badge_mode", enc.from);
    modeLink.href = `${enc.map_slug}${location.protocol !== "https:" ? ".html" : ""}`;
    titleGroup.appendChild(modeLink);

    const copyBtn = create_el("button", "enc_copy_btn", t("enc_copy_link"));
    copyBtn.type = "button";
    copyBtn.addEventListener("click", (event) => {
        const sourceUrl = window.location.href.split("?")[0];
        navigator.clipboard.writeText(`${sourceUrl}?id=${enc.id}`);
        show_copied_toast(event.clientX, event.clientY);
    });
    header.appendChild(copyBtn);

    // Locations
    if (enc.locations && enc.locations.length > 0) {
        const locRow = card.appendChild(create_el("div", "enc_locations"));
        enc.locations.forEach((loc) => {
            const pill = locRow.appendChild(create_el("span", "enc_loc_pill"));
            const floorText = loc.floor_num > 0
                ? `${t("enc_floor", { num: loc.floor_num })} (${loc.floor_name})`
                : loc.floor_name;
            let label = floorText;
            if (loc.section === "Final") {
                label += ` · ${t("enc_final")}`;
            }
            if (loc.stage_name && loc.stage_name !== enc.name) {
                label += ` · ${loc.stage_name}`;
            }
            pill.appendChild(create_el("span", "", label));

            if (loc.key) {
                const keyText = loc.key_inverse
                    ? t("enc_only_without_key", { key: loc.key })
                    : t("enc_only_with_key", { key: loc.key });
                pill.appendChild(create_el("span", "enc_loc_key", `(${keyText})`));
            }

            if (loc.wave_link) {
                const wLink = create_el("a", "", `[${t("enc_waveset")}]`);
                wLink.href = loc.wave_link;
                pill.appendChild(wLink);
            }
        });
    }

    // Intro lore
    if (enc.lore) {
        const loreBox = card.appendChild(create_el("div", "enc_lore"));
        render_morecolor_lines(loreBox, enc.lore);
    }

    // Conditional variants (nested toggles) or flat choices
    if (enc.variants && enc.variants.length > 0) {
        const varList = card.appendChild(create_el("div", "enc_variants"));
        enc.variants.forEach((v) => {
            const vDetails = varList.appendChild(create_el("details", "enc_variant"));
            const vSummary = vDetails.appendChild(create_el("summary", "enc_variant_summary"));
            vSummary.appendChild(create_el("span", "enc_chevron", "▸"));
            const vHead = vSummary.appendChild(create_el("div", "enc_variant_head"));
            vHead.appendChild(create_el("span", "enc_cond_badge", v.condition));
            vHead.appendChild(create_el("span", "secondary enc_variant_count", t("enc_choices_count", { n: (v.choices || []).length })));

            const vBody = vDetails.appendChild(create_el("div", "enc_variant_body"));
            if (v.lore) {
                const vLore = vBody.appendChild(create_el("div", "enc_lore"));
                render_morecolor_lines(vLore, v.lore);
            }
            const vChoices = vBody.appendChild(create_el("div", "enc_choices"));
            (v.choices || []).forEach((ch) => vChoices.appendChild(render_choice(ch)));
        });
    } else {
        const choicesBox = card.appendChild(create_el("div", "enc_choices"));
        (enc.choices || []).forEach((ch) => {
            choicesBox.appendChild(render_choice(ch));
        });
    }

    return card;
}

function build_search_blob(enc) {
    const parts = [
        enc.name,
        enc.raw_name || "",
        enc.from,
        enc.from_key,
        enc.lore || "",
        enc.func || "",
    ];
    (enc.locations || []).forEach((l) => {
        parts.push(l.floor_name || "", l.stage_name || "", l.stage_raw || "");
    });
    const collectChoices = (list) => {
        (list || []).forEach((c) => {
            parts.push(c.name || "", c.raw_name || "", c.desc || "", c.condition || "");
            const o = c.outcome || {};
            (o.effects || []).forEach((e) => parts.push(e.text || ""));
            (o.lore || []).forEach((l) => parts.push(l));
            (o.branches || []).forEach((b) => {
                parts.push(b.condition || "");
                (b.effects || []).forEach((e) => parts.push(e.text || ""));
            });
        });
    };
    collectChoices(enc.choices);
    (enc.variants || []).forEach((v) => {
        parts.push(v.condition || "", v.lore || "");
        collectChoices(v.choices);
    });
    return parts.join(" ");
}

function render_list(goto = false) {
    const container = document.getElementById("enc_list");
    container.innerHTML = "";
    encounter_by_contents = {};

    const q = filter_query.trim().toLowerCase();
    let shown = 0;

    encounter_data.forEach((enc) => {
        const blob = build_search_blob(enc);
        encounter_by_contents[blob] = enc;

        if (filter_from !== null && enc.from_key !== filter_from) {
            return;
        }
        if (q && !blob.toLowerCase().includes(q)) {
            return;
        }

        container.appendChild(render_encounter_card(enc));
        shown += 1;
    });

    const countEl = document.getElementById("enc_count");
    if (countEl) {
        countEl.textContent = t("enc_count", { shown, total: encounter_data.length });
    }

    if (goto) {
        const targetId = new URLSearchParams(window.location.search).get("id");
        if (targetId) {
            interface_goto(targetId);
        }
    }
}

function show_copied_toast(clientX, clientY) {
    const notification = create_el("div", "notify_copied", t("link_copied"));
    notification.style.setProperty("--top", `${clientY + window.scrollY - 32}px`);
    document.body.appendChild(notification);
    notification.style.left = `${clientX - notification.getBoundingClientRect().width / 2}px`;
    setTimeout(() => notification.remove(), 1000);
}

function interface_goto(eid) {
    if (!eid) return;
    let el = document.querySelector(`.enc_card[data-id='${eid}']`);
    if (!el) {
        // Reset filters if the target encounter is currently filtered out
        if (filter_from !== null || filter_query) {
            filter_from = null;
            filter_query = "";
            const input = document.getElementById("enc_filter_input");
            if (input) input.value = "";
            document.querySelectorAll("#gtags .gtag").forEach((g, idx) => {
                g.classList.toggle("active", idx === 0);
            });
            render_list(false);
            el = document.querySelector(`.enc_card[data-id='${eid}']`);
        }
    }

    if (el) {
        document.querySelectorAll(".enc_card.highlight_bg").forEach((h) => {
            clearTimeout(h.dataset.timeout_id);
            h.classList.remove("highlight_bg");
        });
        el.scrollIntoView({ behavior: "smooth", block: "center" });
        el.classList.add("highlight_bg");
        el.dataset.timeout_id = setTimeout(() => el.classList.remove("highlight_bg"), 3000);
    } else {
        const notifContainer = document.body.appendChild(create_el("div", "notify_container"));
        const notif = notifContainer.appendChild(create_el("div", "notify_notfound", t("enc_not_found")));
        notif.style.padding = "4px";
        setTimeout(() => notifContainer.remove(), 2000);
    }
}

// Ctrl+K fuzzy search modal (matching artifacts.js)
document.addEventListener("keydown", (event) => {
    if (event.code === "KeyK" && event.ctrlKey) {
        event.preventDefault();
        open_search();
    } else if (event.code === "Escape") {
        close_search();
    }
});

let search_open = false;
function open_search() {
    if (search_open) return;
    search_open = true;
    const sc = document.body.appendChild(create_el("div", "search_container"));
    const search = sc.appendChild(create_el("div", "search_box"));
    const input = search.appendChild(create_el("input", "search_input"));
    const results = search.appendChild(create_el("div", "search_results"));
    input.focus();

    input.addEventListener("input", () => {
        results.innerHTML = "";
        const uf = new uFuzzy(UFUZZY_OPTS);
        const haystack = Object.keys(encounter_by_contents);
        const idxs = uf.filter(haystack, input.value);
        if (!idxs) return;
        const info = uf.info(idxs, haystack, input.value);
        const order = uf.sort(info, haystack, input.value);

        order.slice(0, 12).forEach((ordIdx) => {
            const enc = encounter_by_contents[haystack[info.idx[ordIdx]]];
            const res = results.appendChild(create_el("div", "search_result"));
            const nameEl = res.appendChild(create_el("div", "", `${enc.name} (${enc.from})`));
            nameEl.style.fontWeight = "600";
            res.appendChild(create_el("div", "secondary", t("click_to_view", { name: enc.name })));
            res.addEventListener("click", () => {
                interface_goto(enc.id);
                close_search();
            });
        });
    });

    sc.addEventListener("click", (event) => {
        if (event.target.classList.contains("search_container")) {
            close_search();
        }
    });
}

function close_search() {
    if (!search_open) return;
    search_open = false;
    const sc = document.querySelector(".search_container");
    if (sc) sc.remove();
}

function sleep(ms) {
    return new Promise((resolve) => setTimeout(resolve, ms));
}

async function init() {
    const filterInput = document.getElementById("enc_filter_input");
    if (filterInput) {
        filterInput.placeholder = t("enc_search_placeholder");
        filterInput.addEventListener("input", () => {
            filter_query = filterInput.value;
            render_list(false);
        });
    }

    const gtags = document.getElementById("gtags");
    source_types.forEach((src, i) => {
        const tag = gtags.appendChild(create_el("div", i === 0 ? "gtag active" : "gtag", src.label));
        tag.addEventListener("click", () => {
            filter_from = src.key === "All" ? null : src.key;
            document.querySelectorAll("#gtags .gtag").forEach((g) => g.classList.remove("active"));
            tag.classList.add("active");
            render_list(false);
        });
    });

    let iters = 0;
    while (!MORECOLORS_LOADED && iters < 50) {
        await sleep(100);
        iters += 1;
    }

    const res = await fetch("data/encounters.json");
    encounter_data = await res.json();
    render_list(true);
}

init();
