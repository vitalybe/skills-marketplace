# Patterns

The runtime, visual system and building blocks for a web video presentation. Use what the outline needs; every block is driven by `t` alone.

## Visual system

Defaults. When the product has its own look (recreated screens), use the product's styles inside its panels and keep this system for the chrome around them.

- **Stage:** 1920x1080, light blue-grey background (`#e4ebf7`) with a faint dot grid (`radial-gradient(#c9d5ea 1.5px, transparent 1.5px)` at 40 px). Page and control bar dark (`#0b1220`).
- **Type:** Poppins (Google Fonts) with a system fallback; a monospace stack for code, ids and paths.
- **Sizes on the stage:** labels 20 px bold uppercase with letter-spacing; body 22-30 px; card titles 26-42 px; key lines 32-54 px; hero title 84 px. Nothing under 20 px.
- **Color roles** (one meaning each, kept across scenes):
  - blue `#0066fa`: primary system, main flow, links
  - green `#17b26a`: success, done, returned data
  - orange `#f97316`: attention, gates, highlight rings
  - purple `#7a5af8`: a second system or external platform
  - amber `#f79009`, dashed border on `#fffaeb`: planned, not built yet
  - red `#dc2626`: private, danger, errors
  - ink `#101828`, secondary text `#475467`, muted `#667085`, lines `#d0d5dd`
- **Cards:** white, 18 px radius, 2 px line-colored border (or a role color), soft shadow `0 6px 20px rgba(16,24,40,.08)`. Variants: a role-color border; a dark card (`#101828`, white text) for "the rule"; a key-line card (3 px blue border, 38 px semibold, blue glow); planned (dashed amber plus a `PLANNED` pill on the top-right edge).
- **Pills and tags:** rounded capsules, 20 px bold. Status tags filled (TODAY green, PLANNED amber); label pills on arrows outlined in the arrow's color, monospace for API names.

## Runtime skeleton

```js
const clamp=(x,a=0,b=1)=>Math.min(b,Math.max(a,x));
const ease=x=>x<.5?4*x*x*x:1-Math.pow(-2*x+2,3)/2;      // cubic in-out
const seg=(t,a,b)=>ease(clamp((t-a)/(b-a)));
const lerp=(a,b,k)=>a+(b-a)*k;
const RM=matchMedia('(prefers-reduced-motion: reduce)').matches;
const slug=s=>s.toLowerCase().replace(/[^a-z0-9]+/g,'-').replace(/^-|-$/g,'');

const SCENES=[];  // {start,end,title,chapter,n,id,el,items,kf,pulses}
let cur;
// Each scene is one layer: <div class="ly"><div class="cam">...</div><div class="ovl">...</div></div>.
// .cam holds content (moves with the camera), .ovl holds fixed overlays.
function scene(dur,chapter,title,build){
  const start=SCENES.length?SCENES.at(-1).end:0;
  const base=slug(title);let id=base,k=1;while(SCENES.some(s=>s.id===id))id=base+'-'+(++k);
  cur={start,end:start+dur,title,chapter,n:SCENES.length+1,id,items:[],kf:[],pulses:[] /* + el, cam, ovl, svg */};
  SCENES.push(cur);build(cur.start,cur.end);
}
// windows are [a,b] in seconds relative to the scene start; b=null means "until the scene ends".
// Several windows let an item leave and come back.
function add(el,wins,o={}){cur.items.push({el,wins:wins.map(([a,b])=>[cur.start+a,b==null?1e9:cur.start+b]),pop:o.pop,o:-1});return el;}
function cam(a,s,cx=960,cy=540,dur=1.6){cur.kf.push([cur.start+a,s,cx,cy,dur]);}

function render(t){
  // per layer: opacity = min(fade in over .25 s after start, fade out over .25 s before end); display:none when 0
  // per item: v = max over windows of min(clamp((t-a)/.35), clamp((b-t)/.35)); round v to 1/50 and skip the
  //   DOM write when unchanged; pop items also get translateY((1-v)*14px)
  // camera: fold the keyframes with seg(t, ta, ta+dur), clamp the translate so the stage edge never shows,
  //   cache the transform string and write only when it changes; identity when RM
  // pulses: getPointAtLength(k*len) along their path while inside their window
  // header, scrubber fill, time readout; on scene change -> writeHash(false)
}
```

Main loop: `requestAnimationFrame`, advance `t` by `min(now-last, 100)/1000` so a background tab does not jump. Re-render on `resize` and on `document.fonts.ready` (layout shifts when the web font arrives, and measured rings depend on it). Expose `window.__seek(t)`, `window.__T` and `window.__SCENES` for screenshots and review.

Simple demo pages can skip the builder and use declarative windows in the markup instead: `data-a` / `data-b` (absolute seconds) on any element, `data-on="cls@a:b;cls2@c:d"` to toggle classes in a window. One generic loop in `render(t)` applies them. Prefer the `scene()` builder whenever there are more than a handful of scenes.

## Deep links

```js
function sceneAt(t){let s=SCENES[0];for(const x of SCENES)if(t>=x.start)s=x;return s;}
function timeFromHash(){
  const h=decodeURIComponent(location.hash.slice(1));if(!h)return null;
  const m=h.match(/^t=(\d+(?:\.\d+)?)$/);if(m)return +m[1];
  const [id,off]=h.split('@');const s=SCENES.find(x=>x.id===id);
  return s?Math.min(s.start+(+off||0),s.end-.01):null;
}
let lastHash='';
function writeHash(exact){
  const s=sceneAt(t),off=t-s.start;
  const h='#'+s.id+(exact&&off>=.5?'@'+off.toFixed(1):'');
  if(h!==lastHash){lastHash=h;history.replaceState(null,'',h);}
}
addEventListener('hashchange',()=>{if(location.hash!==lastHash){const x=timeFromHash();if(x!=null){setPlay(false);seek(x);}}});
// on load: const q=new URLSearchParams(location.search), at=timeFromHash() ?? (q.has('t') ? +q.get('t') : null);
//   if(at!=null){t=at;playing=false;}   // a link opens paused at its moment
// writeHash(true) on pause, on every seek (keys, marker click) and on scrubber pointerup
// writeHash(false) from render() when the scene changes during playback
// 'L' (and a small link button): writeHash(true), navigator.clipboard.writeText(location.href), toast "Link copied"
```

`replaceState` keeps the back button clean and does not fire `hashchange`, so the page never reacts to its own writes.

## Building blocks: explainer

- **box(x, y, w, html, a, b, cls):** an absolutely placed card. A node variant takes a title plus one-line subtitle.
- **Phase caption:** a small tag at the top-left naming the current pass of a scene ("PASS 2 - THE SERVER"), swapped as the scene's phases replace each other.
- **Arrow:** an SVG polyline with a rounded stroke and a triangular head computed from the last segment. Options: color, dashed (async, optional or planned paths), a label pill at the middle segment, no head.
- **Pulse:** a dot (solid core plus a soft halo, optional label above it) that travels an arrow's path inside a window, fading at both ends. Use it to show a handoff or a request going out and coming back, one or two at a time.
- **Pipeline / lane:** a row of stage boxes joined by arrows, with gate pills on the edges. Build it once, reuse it at the top of later scenes, and highlight the stage the scene is about.
- **Sequence diagram:** actor boxes across the top, thin vertical lifelines, horizontal message arrows appearing in order with a label pill above each; responses in a different role color.
- **Code panel:** dark (`#0f172a`), monospace 22 px on 32 px rows, a caption bar with the file path, light syntax coloring (keys, values, comments). Line-range highlights (yellow wash plus a left bar) step through the code while a note card beside it swaps to explain each highlighted range. Add a "(trimmed)" footnote when lines were omitted.
- **Table:** a dark header row, then rows appearing one by one (each row its own element so it can fade in and be ringed).
- **Chips:** a row of small centered boxes, staggered 0.4 s, optionally joined by short arrows (a mini flow).
- **State strip:** the states of a lifecycle as a row of boxes, the interesting ones in role colors.
- **Key-line card:** the takeaway in quotes, large, full width, near the bottom; often the last beat of a scene and repeated in the recap.
- **Highlight tour:** a list of `[t, [x, y, w, h]]` stops; a glowing ring (5 px blue border, 22 px radius, blue glow) sits on each rect until the next stop. This is the main focus device in explainer scenes: build the content, then tour it while the viewer reads. A second pass of the tour over the same items is a good recap within a scene.

## Building blocks: demo

- **Recreated screens:** HTML/CSS panels built from data with `textContent`, copied from the product's real styles, inside a window frame (rounded, large shadow). A drawn browser bar (traffic lights, back/forward, reload, address, signed-in user chip) makes it read as the real app.
- **Measured rings:** a ring targets a CSS selector, measured from the element's bounding box every frame (divide by the current scale), so it follows layout, scroll and zoom. Pulse it gently (1.2 s scale 1 to 1.025). Orange for "look here", blue for "this changed".
- **Cursor:** steps of `[selector, arrive, press, release]`. It glides from the previous target (or a start point) to the element's center, adds a hover class on arrival and a pressed class (plus a 4 px dip) between press and release, and fades out when the next step is far away.
- **Typing:** text revealed character by character over a duration, with a blinking caret while typing; a variant walks text nodes so bold or colored spans survive.
- **Agent / tool steps:** a spinner that becomes a check at a set time; a collapsed "N steps" row for long tool runs; a final link card with a glow.
- **State changes:** class windows (hearted, selected, saved), a small scale bump (0.45 s sine) when something changes, a transient "Saved" toast.
- **Refresh:** reload icon spins, a thin loading bar runs under the address bar, a brief white flash, and the panel shows the post-refresh state.
- **Split view:** two browser windows side by side with "who" labels (avatar, name, role) to show what different users see.
- **Scripted scroll:** measure the final layout once, then animate the panel's translate between measured offsets.
- **Annotation cards:** one array of `[start, end, x, y, w, title, text, {target, key}]`. A colored dot, a bold title and one line, fading in 0.4 s with a small rise, one or two at once, 3-6 s on screen. With a target, a dotted leader line runs from the nearest card edge to the target, measured each frame, and is hidden when it would be longer than about 260 px or the target is off screen. A `key` card is larger with a blue border for the scene's takeaway.

## Title and end cards

- **Title:** a kicker pill, a two-line hero title with the second line in blue, one sub line. Stagger the three 0.3-1.5 s.
- **Summary:** two or three side-by-side boxes comparing the concepts (for example "shared" vs "private"), rows appearing one by one, chips with the limits underneath.
- **End:** recap of the pipeline with each stage lit in turn, the key line, then "planned next" (dashed amber) and "where to read more" or "try it".
