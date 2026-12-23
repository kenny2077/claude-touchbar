// Claude Touchbar website: plays sprite sheets rendered offline by the real Swift renderer (tools/sprites.sh).
// A small version of the app's director decides what Claude does on each strip.
(() => {
  "use strict";
  const reduced = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const REACTIONS = { giggle: .75, hopHop: .8, cheer: .65, lookAround: .9, dropIn: .85, turnJump: .9, spin: 1.1, march: .85, wink: .5, peekaboo: 1.1 };
  // Objects in the world (stage points) and the bridge deck come from sprites.json, written from Sources/World.swift.
  const sheets = {};
  let meta = null, worldImg = null;

  const load = (src) => new Promise((ok) => { const i = new Image(); i.decoding = "async"; i.onload = () => ok(i); i.onerror = () => ok(null); i.src = src; });
  const sheet = (name) => sheets[name] || (sheets[name] = load(`sprites/${name}.${meta.ext}`).then((i) => (sheets[name] = i)));
  const propAt = (x) => Object.keys(meta.props).find((p) => Math.abs(x - meta.props[p][0]) <= meta.props[p][1] / 2);
  const lift = (x) => {   // the arched bridge under Claude (World.archLift)
    const [c, half, top] = meta.bridge, d = Math.abs(x - c) / half;
    return d >= 1 ? 0 : top * (1 - d * d);
  };

  /** One OLED strip: logical height 30 pt, width from its CSS aspect ratio. */
  class Stage {
    constructor(canvas, opts) {
      Object.assign(this, { canvas, ctx: canvas.getContext("2d"), world: false, roam: false, follow: false, hi: false, x: 0, facing: 1,
        mood: "idle", t0: performance.now(), target: null, goal: null, playing: null, pauseUntil: 0, react: null, lastReact: null,
        taps: [], act: "idle", actT0: 0, visible: true, camX: 0, onAct: null }, opts);
      this.resize();
      new ResizeObserver(() => this.resize()).observe(canvas);
      new IntersectionObserver(([e]) => (this.visible = e.isIntersecting)).observe(canvas);
      this.bindPointer();
    }
    resize() {
      const r = this.canvas.getBoundingClientRect(), dpr = Math.min(devicePixelRatio || 1, 3);
      this.canvas.width = Math.max(1, Math.round(r.width * dpr));
      this.canvas.height = Math.max(1, Math.round(r.height * dpr));
      this.viewW = r.height ? 30 * r.width / r.height : 1004;
      this.k = this.canvas.height / 30;
      if (!this.x) this.x = this.world ? 440 : this.viewW / 2;   // the open ground between the tea house and the pond
    }
    get worldW() { return this.world ? 1004 : this.viewW; }
    sheetName(m) { return this.hi && meta.hi.includes(m) ? `hi/${m}` : m; }
    setMood(m, now) {
      if (m === this.mood) return;
      const pm = meta.moods[this.mood];
      if (pm && pm.dx) {   // leaving pacing: stay where Claude was drawn instead of snapping back to its spot
        const i = Math.floor((now - this.t0) / 1000 * meta.fps) % pm.frames;
        this.x = Math.min(this.worldW - 20, Math.max(20, this.x + this.facing * pm.dx[i]));
      }
      this.mood = m; this.t0 = now; sheet(this.sheetName(m));
    }
    toLogical(clientX) { const r = this.canvas.getBoundingClientRect(); return this.camX + (clientX - r.left) / r.width * this.viewW; }
    bindPointer() {
      let down = null;
      this.canvas.addEventListener("pointerdown", (e) => { down = { x: e.clientX, drag: false }; try { this.canvas.setPointerCapture(e.pointerId); } catch {} });
      this.canvas.addEventListener("pointermove", (e) => {
        if (!down) return;
        if (Math.abs(e.clientX - down.x) > 8) down.drag = true;
        if (down.drag && this.roam) { this.release(); this.target = this.toLogical(e.clientX); this.dragging = true; }
      });
      this.canvas.addEventListener("pointerup", (e) => {
        if (!down) return;
        const wasDrag = down.drag; down = null; this.dragging = false;
        if (!wasDrag) this.tap(this.toLogical(e.clientX), performance.now());
      });
      this.canvas.addEventListener("pointercancel", () => { down = null; this.dragging = false; });
    }
    /** Any touch on the bar takes over from the pretend Claude Code activity and whatever Claude was doing. */
    release() {
      if (this.act !== "idle") { this.act = "idle"; this.onAct && this.onAct("idle"); }
      this.playing = null; this.goal = null; this.react = null;
    }
    tap(tx, now) {
      if (meta.moods[this.mood] && meta.moods[this.mood].dx) this.setMood("idle", now);   // pacing: hit-test where Claude is drawn
      const onClaude = Math.abs(tx - this.x) <= 18 && !this.playing;
      this.release();
      if (onClaude) {
        this.taps = this.taps.filter((t) => now - t < 1200).concat(now);
        let pick;
        if (this.taps.length >= 4) { this.taps = []; pick = "spin"; }
        else { const opts = Object.keys(REACTIONS).filter((m) => m !== this.lastReact); pick = opts[Math.floor(Math.random() * opts.length)]; }
        return this.play(pick, now);
      }
      if (!this.roam) return;
      const p = this.world && propAt(tx);
      if (p && meta.acts[p]) { this.goal = p; this.target = meta.acts[p].stand; sheet(`act-${p}`); return; }
      this.target = Math.min(this.worldW - 20, Math.max(20, tx));
    }
    play(reaction, now) {
      this.release();
      this.lastReact = reaction; this.target = null;
      this.react = { until: now + REACTIONS[reaction] * 1000 };
      if (this.mood === reaction) this.mood = null;   // replay the same reaction from its start
      this.setMood(reaction, now);
    }
    setAct(act, now) {
      this.release();
      this.act = act; this.actT0 = now; this.target = null; this.pauseUntil = now + 1500;
    }
    /** What Claude does this frame: an act at an object, a reaction, the pretend activity, or its idle life. */
    step(now, dt) {
      if (this.playing) {
        if ((now - this.playing.t0) / 1000 * meta.fps < meta.acts[this.playing.prop].frames) return;
        this.playing = null; this.pauseUntil = now + 1500;
      }
      if (this.react) {
        if (now < this.react.until) return;
        this.react = null; this.pauseUntil = now + 800;
      }
      if (this.act === "think") {
        const s = (now - this.actT0) / 1000;
        return this.setMood(s >= 20 ? "stargazing" : Math.floor(s / 5) % 2 ? "pacing" : "thinking", now);
      }
      if (this.act === "done" && now - this.actT0 > 8000) { this.act = "idle"; this.onAct && this.onAct("idle"); }
      if (this.act !== "idle") return this.setMood(this.act, now);
      if (!this.roam) return this.setMood("idle", now);
      if (this.target == null && !this.goal && !reduced && now > this.pauseUntil) {
        let t; do { t = 40 + Math.random() * (this.worldW - 80); } while (Math.abs(t - this.x) < 60);
        this.target = t;
      }
      if (this.target != null) {
        const d = this.target - this.x, speed = this.dragging || this.goal ? 150 : 60;
        if (Math.abs(d) < 1) {
          this.x = this.target; this.target = null;
          if (this.goal) { this.facing = meta.acts[this.goal].facing; this.playing = { prop: this.goal, t0: now }; this.goal = null; return; }
          this.pauseUntil = now + 2500 + Math.random() * 3500;
          return this.setMood("idle", now);
        }
        this.x += Math.sign(d) * Math.min(Math.abs(d), speed * dt); this.facing = d > 0 ? 1 : -1;
        return this.setMood("roaming", now);
      }
      this.setMood("idle", now);
    }
    draw(now) {
      const { ctx, canvas, k } = this, s = meta.scale;
      ctx.imageSmoothingEnabled = true; ctx.imageSmoothingQuality = "high";
      ctx.fillStyle = "#000"; ctx.fillRect(0, 0, canvas.width, canvas.height);
      if (this.follow) this.camX = Math.min(Math.max(0, this.x - this.viewW / 2), Math.max(0, 1004 - this.viewW));
      if (this.world && worldImg) {
        const f = Math.floor(now / 1000 * meta.worldFps) % meta.worldFrames;
        ctx.drawImage(worldImg, this.camX * s, f * 30 * s, this.viewW * s, 30 * s, 0, 0, canvas.width, canvas.height);
      }
      if (this.playing) {   // the act clip holds Claude and the object, drawn over that part of the world
        const a = meta.acts[this.playing.prop], img = sheets[`act-${this.playing.prop}`];
        if (img instanceof HTMLImageElement) {
          const i = Math.min(a.frames - 1, Math.floor((now - this.playing.t0) / 1000 * meta.fps)), fw = a.w * s, fh = 30 * s;
          ctx.drawImage(img, (i % meta.cols) * fw, Math.floor(i / meta.cols) * fh, fw, fh, (a.x - this.camX) * k, 0, a.w * k, canvas.height);
          return;
        }
      }
      const name = this.sheetName(this.mood), img = sheets[name], m = meta.moods[this.mood];
      if (!(img instanceof HTMLImageElement) || !m) return;
      let i = Math.floor((now - this.t0) / 1000 * meta.fps);
      i = m.once ? Math.min(i, m.frames - 1) : i % m.frames;
      const sc = name.startsWith("hi/") ? meta.hiScale : s, fw = meta.frameW * sc, fh = meta.frameH * sc;
      const cx = (this.x - this.camX) * k, w = meta.frameW * k;
      ctx.save();
      if (this.facing < 0) { ctx.translate(cx, 0); ctx.scale(-1, 1); ctx.translate(-cx, 0); }
      const up = this.world ? lift(this.x) * k : 0;   // up onto the bridge deck
      ctx.drawImage(img, (i % meta.cols) * fw, Math.floor(i / meta.cols) * fh, fw, fh, cx - w / 2, -up, w, canvas.height);
      ctx.restore();
    }
  }

  /** A small looping screen that plays one mood. */
  class Mini {
    constructor(canvas) { this.canvas = canvas; this.ctx = canvas.getContext("2d"); this.mood = canvas.dataset.mood; this.visible = false;
      new IntersectionObserver(([e]) => { this.visible = e.isIntersecting; if (this.visible) sheet(this.mood); }).observe(canvas); }
    draw(now) {
      const { canvas, ctx } = this, r = canvas.getBoundingClientRect(), dpr = Math.min(devicePixelRatio || 1, 3);
      const w = Math.round(r.width * dpr), h = Math.round(r.height * dpr);
      if (canvas.width !== w) { canvas.width = w; canvas.height = h; }
      ctx.imageSmoothingEnabled = true; ctx.imageSmoothingQuality = "high";
      ctx.fillStyle = "#000"; ctx.fillRect(0, 0, w, h);
      const img = sheets[this.mood], m = meta.moods[this.mood];
      if (!(img instanceof HTMLImageElement)) return;
      const i = reduced ? 0 : Math.floor(now / 1000 * meta.fps) % m.frames, s = meta.scale, fw = meta.frameW * s, fh = meta.frameH * s;
      ctx.drawImage(img, (i % meta.cols) * fw, Math.floor(i / meta.cols) * fh, fw, fh, (w - h * 4) / 2, 0, h * 4, h);
    }
  }

  function wireCopyAndTabs() {
    document.querySelectorAll("[data-installer]").forEach((box) => {
      const tabs = [...box.querySelectorAll("[data-tab]")];
      tabs.forEach((t) => t.addEventListener("click", () => {
        tabs.forEach((o) => o.setAttribute("aria-pressed", String(o === t)));
        box.querySelectorAll("[data-pane]").forEach((p) => (p.hidden = p.dataset.pane !== t.dataset.tab));
      }));
    });
    document.querySelectorAll("[data-copy]").forEach((b) => b.addEventListener("click", async () => {
      const code = [...b.closest("[data-copy-block]").querySelectorAll("code")].find((c) => !c.hidden);
      try { await navigator.clipboard.writeText(code.textContent.trim()); b.textContent = "Copied"; }
      catch { getSelection().selectAllChildren(code); b.textContent = "Selected"; }
      b.classList.add("is-done");
      setTimeout(() => { b.textContent = "Copy"; b.classList.remove("is-done"); }, 1800);
    }));
  }

  /** The worlds, one at a time: the arrow keys under the strip go round them. */
  function wireWorlds() {
    const all = [...document.querySelectorAll(".world-list li")], name = document.getElementById("world-name");
    let at = all.findIndex((li) => li.classList.contains("is-on"));
    const show = (i) => {
      all[at].classList.remove("is-on");
      at = (i + all.length) % all.length;
      const li = all[at];
      li.classList.add("is-on");
      name.textContent = li.textContent;
      li.scrollLeft = 540 / 1004 * li.scrollWidth - li.clientWidth / 2;   // a phone shows part of the strip: start at Claude (540 of 1004 pt)
      for (const d of [-1, 1]) all[(at + d + all.length) % all.length].firstElementChild.loading = "eager";   // the neighbours are ready
    };
    document.querySelectorAll("[data-world]").forEach((b) => b.addEventListener("click", () => show(at + Number(b.dataset.world))));
    show(at);
  }

  function wireMotion() {
    requestAnimationFrame(() => document.querySelectorAll(".rise").forEach((e) => e.classList.add("is-in")));
    let pending = [...document.querySelectorAll(".reveal")], queued = false;
    const check = () => {
      queued = false;
      const edge = innerHeight * .88;
      pending = pending.filter((e) => (e.getBoundingClientRect().top < edge ? (e.classList.add("is-in"), false) : true));
      if (!pending.length) { removeEventListener("scroll", onScroll); clearInterval(safety); }
    };
    const onScroll = () => { if (!queued) { queued = true; requestAnimationFrame(check); } };
    addEventListener("scroll", onScroll, { passive: true });
    addEventListener("resize", onScroll);
    const safety = setInterval(check, 600);   // in case a scroll event never arrives (smooth or programmatic scrolls)
    check();

    // The lid opens on load, then the deck leans back as you scroll past it. Eased every frame, never jumpy.
    const deck = document.querySelector(".deck"), nav = document.querySelector(".nav");
    let tilt = reduced ? 0 : 24, open = false;
    setTimeout(() => { deck.classList.add("is-open"); open = true; }, 120);
    const lean = () => {
      nav.classList.toggle("is-scrolled", scrollY > 8);
      if (!reduced) {
        const r = deck.getBoundingClientRect(), past = Math.min(1, Math.max(0, (120 - r.top) / r.height));
        const want = open ? past * 16 : 24;
        tilt += (want - tilt) * .07;
        deck.style.setProperty("--tilt", `${tilt.toFixed(2)}deg`);
        deck.style.setProperty("--shrink", (1 - past * .05).toFixed(4));
      }
      requestAnimationFrame(lean);
    };
    requestAnimationFrame(lean);
  }

  async function start() {
    wireCopyAndTabs();
    wireWorlds();
    wireMotion();
    meta = await fetch("sprites/sprites.json").then((r) => r.json());
    meta.hi = ["idle", ...Object.keys(REACTIONS)];
    worldImg = await load(`sprites/world.${meta.ext}`);
    await Promise.all(["idle", "roaming"].map(sheet));

    const keys = [...document.querySelectorAll("[data-act]")], rows = [...document.querySelectorAll(".row")];
    const light = (act) => keys.forEach((k) => k.classList.toggle("is-live", k.dataset.act === act && act !== "idle"));
    const hero = new Stage(document.getElementById("hero-stage"), { world: true, roam: true, follow: true, onAct: light });
    const touch = new Stage(document.getElementById("touch-stage"), { hi: true });
    const stages = [hero, touch];
    const minis = [...document.querySelectorAll("canvas.mini")].map((c) => new Mini(c));

    const setAct = (act) => {
      const now = performance.now(), next = act === hero.act && act !== "idle" ? "idle" : act;
      hero.setAct(next, now); light(next);
      if (next === "think") ["thinking", "pacing", "stargazing"].forEach(sheet);
    };
    keys.forEach((k) => k.addEventListener("click", () => setAct(k.dataset.act)));
    const byKey = { Escape: "idle", 1: "searching", 2: "typing", 3: "testing", 4: "shipping", 5: "think", 6: "waiting", 7: "done" };
    addEventListener("keydown", (e) => {
      if (e.metaKey || e.ctrlKey || e.altKey) return;
      const act = byKey[e.key]; if (!act) return;
      const k = keys.find((b) => b.dataset.act === act); k.classList.add("is-down"); setTimeout(() => k.classList.remove("is-down"), 140);
      setAct(act);
    });
    touch.canvas.addEventListener("keydown", (e) => {   // Enter or Space taps Claude
      if (e.key !== "Enter" && e.key !== " ") return;
      e.preventDefault(); touch.tap(touch.x, performance.now());
    });
    meta.hi.forEach((m) => sheet(`hi/${m}`));
    Object.keys(REACTIONS).forEach(sheet);
    Object.keys(meta.acts).forEach((p) => sheet(`act-${p}`));

    let last = performance.now();
    const frame = (now) => {
      const dt = Math.min(.1, (now - last) / 1000); last = now;
      for (const s of stages) { s.step(now, dt); if (s.visible) s.draw(now); }
      const live = hero.act === "idle" || hero.react || hero.playing ? null : hero.mood === "pacing" || hero.mood === "stargazing" ? "thinking" : hero.mood;
      rows.forEach((r) => r.classList.toggle("is-live", r.dataset.mood === live));
      for (const m of minis) if (m.visible) m.draw(now);
      requestAnimationFrame(frame);
    };
    requestAnimationFrame(frame);
  }
  start();
})();
