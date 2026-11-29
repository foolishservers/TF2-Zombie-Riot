// subweapon renderer
// GLOBALS ===================================================
let swr_refresh = false;
let swr_canvas;
let ctx;

let last_mousepos = [0,0];
let campos = [0,0];
let reset_cam = true;

let swr_item = {};
let swr_highlight = {"id": -1, "time":0};

const SWR_FONT_BODY = '16px "Noto Sans", "Noto Sans KR", sans-serif';
const SWR_FONT_ITALIC = 'italic 16px "Noto Sans", "Noto Sans KR", sans-serif';
const SWR_FONT_HEADING = '1.5em "Oswald", "Noto Sans KR", sans-serif';

// MOUSE FUNCTIONS ===================================================
var mousedown = false;
let mouseclick = [false,false,false];
let mousepos = [0,0];

function setPrimaryButtonState(event) {
  if (event.type==="mousedown") {
    mouseclick[event.button] = true;
  };
  if (ctx.canvas.style.cursor==="grab" | ctx.canvas.style.cursor==="grabbing") {
    var flags = event.buttons !== undefined ? event.buttons : event.which;
    mousedown = ((flags & 1) === 1);
  }
};

document.addEventListener('mousemove', function (event) {
  if (ctx !== undefined) {
    bounds = ctx.canvas.getBoundingClientRect();
    mousepos = [event.clientX - bounds.left, event.clientY - bounds.top];
    if ((event.clientX < bounds.left) || (event.clientY < bounds.top) || (event.clientX > bounds.right) || (event.clientY > bounds.bottom)) {
      mousedown = false;
    }
  }
});

function swr_setup() {
  ctx = swr_canvas.getContext("2d");
  swr_canvas.addEventListener("mousedown", setPrimaryButtonState);
  swr_canvas.addEventListener("touchstart", setPrimaryButtonState);
  swr_canvas.oncontextmenu = function() {
    return false;
  }
  swr_canvas.addEventListener("mouseup", setPrimaryButtonState);
}


// DRAW ===================================================
function draw() {
  if (swr_canvas === undefined) {
      return;
  }
  let bbox = ctx.canvas.getBoundingClientRect();
  ctx.canvas.width = bbox.width;
  ctx.canvas.height = bbox.height;

  ctx.clearRect(0, 0, ctx.canvas.width, ctx.canvas.height);
  if (reset_cam) {
    campos = [ctx.canvas.width/2,ctx.canvas.height/2];
    reset_cam=false;
  }

  ctx.save();
  ctx.fillStyle=`rgba(255,0,255,25%)`;
  ctx.strokeStyle="#b4b8ab33";
  ctx.lineWidth = 2;
  ctx.setLineDash([5]);
  ctx.beginPath();
  let xscroll = (campos[0]%(ctx.getLineDash()[0]*2));
  let yscroll = (campos[1]%(ctx.getLineDash()[0]*2));
  ctx.moveTo(xscroll, campos[1]); ctx.lineTo(ctx.canvas.width+xscroll, campos[1]);
  ctx.moveTo(campos[0], yscroll); ctx.lineTo(campos[0], ctx.canvas.height+yscroll);
  ctx.stroke();
  ctx.restore();

  ctx.fillStyle=`rgba(255,0,0,50%)`;

  ctx.canvas.style.cursor = "grab";
  const root_x = campos[0] - 38;
  const root_y = campos[1] - 38;
  parse_main(swr_item, root_x, root_y, root_x, root_y, "a");
  if (swr_highlight.valid===false) {
    swr_highlight = {
      "id": -1,
      "time": 0
    }
    particles.push({
      "pos": [(ctx.canvas.width/2), 32],
      "start": Date.now(),
      "text": t("subweapon_not_found"),
      "bgcolor": [200, 50, 22],
      "maxtime": 2000,
      "aftertime": 2000*0.9,
      "fixed": true
    })
  }
  particles_tick();
  prerun=render(prerun);
  run=render(run);
  postrun=render(postrun);

  if (mousedown) {
    campos[0] += (mousepos[0]-last_mousepos[0]);
    campos[1] += (mousepos[1]-last_mousepos[1]);
    ctx.canvas.style.cursor = "grabbing";
  }

  mouseclick=[false,false,false];
  last_mousepos=mousepos;
  window.requestAnimationFrame(draw);
}

// UI FUNCS ===================================================
prerun = []
run = []
postrun = []
particles = []
const NODE_X_STEP = 76 + 64;
const NODE_Y_STEP = 76 + 24;
const SW_ID_ALPHABET = "abcdefghijklmnopqrstuvwxyz";
function sw_id_token(idx) {
  return idx < SW_ID_ALPHABET.length ? SW_ID_ALPHABET[idx] : `_${idx}_`;
}
function calc_subtree_height(node) {
  if (!node || !node.subweapons || !Array.isArray(node.subweapons.items) || node.subweapons.items.length === 0) {
    return NODE_Y_STEP;
  }
  let total = 0;
  for (const child of node.subweapons.items) {
    total += calc_subtree_height(child);
  }
  return Math.max(NODE_Y_STEP, total);
}
function parse_main(data, x, y, px, py, sw_id) {
  const xoff = x - campos[0];
  const yoff = y - campos[1];

  if (sw_id.length!==1) {
    // Draw line from parent to own
    prerun.push({
      "type": "line",
      "lineWidth": 5,
      "strokeStyle": "#cbc7c0",
      "from": [px+38, py+38],
      "to": [x+38, y+38]
    });
  };

  // Draw rect
  run.push({
    "type": "button",
    "fillStyle": "#282828",
    "strokeStyle": "#ccc8c1",
    "pos": [x,y],
    "size": [76,76],
    "onhover": {
      "fillStyle": "#333333",
      "func": function(data) {
        let totalHeight = 70;
        let maxWidth = 0;
        let element_queue = [];
        let tooltip_yoff = 0; // Tooltip Y Offset
        // Draw weapon name
        element_queue.push({
          "type": "text",
          "fillStyle": "#ccc8c1",
          "textAlign": "center",
          "text": data.name,
          "pos": [mousepos[0], mousepos[1]+totalHeight+tooltip_yoff],
          "font": SWR_FONT_HEADING
        });
        let size = calc_text_size(SWR_FONT_HEADING, data.name);
        totalHeight += size.height + 5;
        maxWidth = Math.max(maxWidth, size.width)

        // Draw weapon tags, author
        secondary_text = [];
        if (Object.keys(data.tags).length !== 0) {
          data.tags.forEach(el => {if (!el.includes("#")) { data.tags[data.tags.indexOf(el)]=`#${el}`}}); // Prepend # to each tag once
          secondary_text.push(data.tags.join(" "));
        };
        if (data.author!==undefined) { 
          data.author.split("\n").forEach(line => {
            line=remove_morecolors(line); // TODO morecolors renderer
            secondary_text.push(line);
          });
        };
        if (data.faction!=="") { secondary_text.push(t("faction", {val: data.faction})) };
        if (data.archetype!=="") { secondary_text.push(t("archetype", {val: data.archetype})) };


        secondary_text.forEach(line => {
          element_queue.push({
            "type": "text",
            "fillStyle": "#95948f", //secondary color
            "textAlign": "center",
            "text": line,
            "pos": [mousepos[0], mousepos[1]+totalHeight+tooltip_yoff],
            "font": SWR_FONT_ITALIC
          });
          size = calc_text_size(SWR_FONT_ITALIC, line);
          totalHeight += size.height + 10;
          maxWidth = Math.max(maxWidth, size.width)
        });

        // Draw weapon desc
        if (data.description) {
          data.description.split("\n").forEach(line => {
            line=remove_morecolors(line); // TODO morecolors renderer
            element_queue.push({
              "type": "text",
              "fillStyle": "#ccc8c1",
              "textAlign": "center",
              "text": line,
              "pos": [mousepos[0], mousepos[1]+totalHeight+tooltip_yoff],
              "font": SWR_FONT_BODY
            });
            size = calc_text_size(SWR_FONT_BODY, line);
            totalHeight += size.height + 5;
            maxWidth = Math.max(maxWidth, size.width)
          });
        }

        // Draw weapon attributes
        let attr_box_height = 0;
        let attr_box_y;
        if (Object.keys(data["attributes"]).length>0) {
          totalHeight += 10;
          attr_box_y = totalHeight-16;
          totalHeight += 5;
          ATTRIBUTE_TYPES.forEach(attr_type => {
              if (attr_type in data["attributes"]) {
                  data["attributes"][attr_type].forEach(attribute => {
                      attribute.split("\n").forEach(line => {
                        element_queue.push({
                          "type": "text",
                          "fillStyle": attr_type==="positive" ? "#99CCFF" : (attr_type==="negative" ? "#FF4040" : "#ccc8c1"),
                          "textAlign": "center",
                          "text": line,
                          "pos": [mousepos[0], mousepos[1]+totalHeight+tooltip_yoff],
                          "font": SWR_FONT_BODY
                        });
                        size = calc_text_size(SWR_FONT_BODY, line);
                        totalHeight += size.height + 5;
                        attr_box_height += size.height + 5;
                        maxWidth = Math.max(maxWidth, size.width)
                      });
                  });
              };
          });
        };
        // push bg first, then content
        postrun.push({
          "type": "rect",
          "fillStyle": "#181a1b",
          "strokeStyle": "#ccc8c1",
          "lineWidth": 1,
          "size": [maxWidth+50,16+50+(totalHeight-70)],
          "pos": [mousepos[0]-(maxWidth/2)-25, mousepos[1]+15+tooltip_yoff]
        });
        if (Object.keys(data["attributes"]).length>0) {
          postrun.push({
            "type": "rect",
            "fillStyle": "#26292b",
            "size": [maxWidth+50-32,attr_box_height+10],
            "pos": [mousepos[0]-(maxWidth/2)-25+16, mousepos[1]+attr_box_y+tooltip_yoff]
          });
        };
        postrun = postrun.concat(element_queue);
      },
      "args": [data]
    },
    "onrclick": {
      "args": [data],
      "func": function(data) {
        // copy link
        let source_url = window.location.href.split('?')[0]; // get url w/o params
        navigator.clipboard.writeText(`${source_url}?wid=${swr_item.wid}&swid=${sw_id}`);
        particles.push({
          "pos": [mousepos[0]-campos[0], mousepos[1]-32-campos[1]],
          "start": Date.now(),
          "text": t("link_copied"),
          "bgcolor": [83, 123, 22],
          "maxtime": 1000,
          "aftertime": 0,
        })
      }
    }
  })

  // Weapon Icon
  postrun.push({
    "type": "image",
    "pos": [x+7, y+7],
    "size": [64,64],
    "path": data.icon.length>0 ? data.icon : `${ASSET_PREFIX}static/img/missing_item_gray.svg`
  })

  // Weapon Cost
  if (!(swr_item.type==="weaponkit" && sw_id.length===2) && data.cost) {
    let size = calc_text_size(SWR_FONT_BODY, data.cost);
    const top = (y+74)-size.height-5;
    postrun.push({ // bg
      "type": "roundrect",
      "fillStyle": "rgba(83, 123, 22, 50%)",
      "pos": [x,top],
      "size": [size.width,size.height+6]
    });
    postrun.push({ // text
      "type": "text",
      "fillStyle": "#ffffff",
      "textAlign": "left",
      "text": data.cost,
      "pos": [x,top+size.height+2.5],
      "font": SWR_FONT_BODY
    });
  };

  // Highlight overlay
  if (swr_highlight.id===sw_id) {
    swr_highlight.valid = true;
    let alpha = Math.abs(Math.sin(Date.now()/400))*30;
    if ( (swr_highlight.time>Date.now()) || (swr_highlight.time!==0 && alpha>1) ) {
      postrun.push({
        "type": "roundrect",
        "fillStyle": `rgba(255, 255, 255, ${alpha}%)`,
        "pos": [x,y],
        "size": [76, 76]
      });

      // pan camera to item, cancel if user drags
      if (swr_highlight.panstate===undefined) {
        swr_highlight.posx = (campos[0]-xoff-36);
        swr_highlight.posy = (campos[1]-yoff-36);
        swr_highlight.panstate = false;
      } else if (swr_highlight.panstate===false) {
        campos[0]+=(swr_highlight.posx - campos[0])/6;
        campos[1]+=(swr_highlight.posy - campos[1])/6;
        let dist = Math.sqrt((swr_highlight.posx-campos[0])**2 + (swr_highlight.posy-campos[1])**2);
        if (dist < 1 || mousedown) {
          swr_highlight.panstate = true;
        }
      }
    } else {
      swr_highlight.id = -1
      swr_highlight.time = 0
      swr_highlight.panstate = undefined;
    }
  }

  if (data.subweapons!==undefined && data.subweapons.items !== undefined && data.subweapons.items.length > 0) {
    const children = data.subweapons.items;
    const child_heights = children.map(calc_subtree_height);
    const total_height = child_heights.reduce((sum, h) => sum + h, 0);
    let cur_y = y - total_height / 2;
    children.forEach(function(val, idx){
      const ch_h = child_heights[idx];
      const child_x = x + NODE_X_STEP;
      const child_y = cur_y + ch_h / 2;
      cur_y += ch_h;
      const new_sw_id = sw_id + sw_id_token(idx);
      parse_main(val, child_x, child_y, x, y, new_sw_id);
    });
  };
}

// Draw text popups (such as "Link copied!")
let last_time = Date.now();
function particles_tick() {
  let dt = Date.now() - last_time;
  particles.forEach((particle, idx) => {
    let lifetime = Date.now() - particle.start;
    if (lifetime <= particle.maxtime) {
      // move
      let opacity = 1;
      if (lifetime > particle.aftertime) {
        let total = particle.maxtime - particle.aftertime;
        particle.pos[1] -= dt/(total/20);
        opacity = (total-(lifetime-particle.aftertime))/total;
      }
      // render
      let size = calc_text_size(SWR_FONT_BODY, particle.text);
      if (!particle.fixed) {
        particle.pos[0] += campos[0];
        particle.pos[1] += campos[1];
      }
      postrun.push({ // bg
        "type": "roundrect",
        "fillStyle": `rgba(${particle.bgcolor.join(",")}, ${50*opacity}%)`,
        "pos": [particle.pos[0]-(size.width/2)-4, particle.pos[1]-4],
        "size": [size.width+8,size.height+8]
      });
      postrun.push({ // text
        "type": "text",
        "fillStyle": `rgba(255, 255, 255, ${100*opacity}%)`,
        "textAlign": "left",
        "text": particle.text,
        "pos": [particle.pos[0]-(size.width/2), particle.pos[1]+size.height-1],
        "font": SWR_FONT_BODY
      });
      if (!particle.fixed) {
        particle.pos[0] -= campos[0];
        particle.pos[1] -= campos[1];
      }
    } else {
      particles.splice(idx,1);
    }
  });
  last_time = Date.now();
}

IMG_CACHE = {};
function render(arr) {
  arr.forEach(function(element) {
    if (element.type === "text") {
      ctx.save()
      ctx.fillStyle=element.fillStyle;
      ctx.textAlign=element.textAlign;
      ctx.font = element.font;
      ctx.fillText(element.text, ...element.pos);
      ctx.restore();
    } else if (element.type === "line") {
      ctx.save();
      ctx.beginPath();
      ctx.strokeStyle=element.strokeStyle;
      ctx.lineWidth=element.lineWidth;
      ctx.moveTo(...element.from);
      ctx.lineTo(...element.to);
      ctx.stroke();
      ctx.restore();
    } else if (element.type === "button") {
      ctx.save();
      ctx.beginPath();
      ctx.fillStyle=element.fillStyle;
      events = UiRect(ctx,...element.pos,...element.size,element.onhover)
      if (events.includes("hover")) {
        ctx.fillStyle = element.onhover.fillStyle;
      }
      if (events.includes("rclick")) {
        element.onrclick.func(...element.onrclick.args);
      }
      ctx.fill();
      if (element.strokeStyle !== undefined) {
        ctx.lineWidth = 2;
        ctx.strokeStyle = element.strokeStyle;
        ctx.stroke();
      }
      ctx.restore();
    } else if (element.type === "rect") {
      ctx.save();
      ctx.beginPath();
      ctx.rect(...element.pos,...element.size);
      ctx.fillStyle=element.fillStyle;
      ctx.fill();
      if (element.strokeStyle !== undefined) {
        ctx.lineWidth = element.lineWidth;
        ctx.strokeStyle = element.strokeStyle;
        ctx.stroke();
      }
      ctx.restore();
    } else if (element.type === "roundrect") {
      ctx.save();
      ctx.beginPath();
      ctx.roundRect(...element.pos,...element.size,5);
      ctx.fillStyle=element.fillStyle;
      ctx.fill();
      if (element.strokeStyle !== undefined) {
        ctx.lineWidth = element.lineWidth;
        ctx.strokeStyle = element.strokeStyle;
        ctx.stroke();
      }
      ctx.restore();
    } else if (element.type === "image") {
      if (IMG_CACHE[element.path]===undefined) {
        IMG_CACHE[element.path] = new Image();
        IMG_CACHE[element.path].src = element.path;
      };
      let cached = IMG_CACHE[element.path];
      if (cached.then === undefined) {
        ctx.drawImage(cached,element.pos[0],element.pos[1],element.size[0],element.size[1])
      };
    }
  })
  return [];
}

// UTIL ===================================================
function UiRect(ctx,x,y,w,h,onhover) {
  ctx.roundRect(x,y,w,h,5);
  if (mousepos[0]>=x && mousepos[0]<=x+w && mousepos[1]>=y && mousepos[1]<=y+h && ctx.canvas.matches(":hover")) {
    onhover.func(...onhover.args);
    events = ["hover"];
    if (mouseclick[2]) { events.push("rclick") };
    return events;
  }
  return [];
}
function longestString(array) {
    return array.reduce(function (a, b) {
        return a.length > b.length ? a : b;
    });
}
function calc_text_size(font, text) {
  ctx.save();
  ctx.font = font;
  res = ctx.measureText(text);
  res.height = res.actualBoundingBoxAscent + res.actualBoundingBoxDescent;
  ctx.restore();
  return res;
}
