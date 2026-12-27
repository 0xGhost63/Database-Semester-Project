/* ==========================================================================
   CUI ExamStash - Interactive UI & Two26 GSAP Motion Engine
   Gracefully degrades if GSAP CDNs are blocked or reduced-motion is enabled.
   ========================================================================== */

(() => {
  const prefersReduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const isTouch = window.matchMedia("(pointer: coarse)").matches;
  const hasGSAP = typeof window.gsap !== "undefined";

  if (hasGSAP) {
    const plugins = [];
    if (typeof window.ScrollTrigger !== "undefined") plugins.push(window.ScrollTrigger);
    if (typeof window.SplitText !== "undefined") plugins.push(window.SplitText);
    if (typeof window.DrawSVGPlugin !== "undefined") plugins.push(window.DrawSVGPlugin);
    if (plugins.length) window.gsap.registerPlugin(...plugins);
  }

  // Exact required cheeky alert for DB Lab Requirement #4
  const DROP_ALERT_MSG = "Hehe..you can't,uncomment the code first !(Dangerous !!!)";

  function initDropGuards() {
    document.querySelectorAll("[data-drop-trigger]").forEach((btn) => {
      btn.addEventListener("click", (e) => {
        e.preventDefault();
        window.alert(DROP_ALERT_MSG);
      });
    });
  }

  function initDeleteConfirm() {
    document.querySelectorAll("[data-confirm-delete]").forEach((form) => {
      form.addEventListener("submit", (event) => {
        if (!window.confirm("Delete this record from the table?")) {
          event.preventDefault();
        }
      });
    });
  }

  function initCopyButtons() {
    document.querySelectorAll("[data-copy-target]").forEach((btn) => {
      btn.addEventListener("click", async () => {
        const targetId = btn.getAttribute("data-copy-target");
        const el = document.getElementById(targetId);
        if (!el) return;
        try {
          await navigator.clipboard.writeText(el.textContent || "");
          const orig = btn.textContent;
          btn.textContent = "Copied!";
          window.setTimeout(() => { btn.textContent = orig; }, 1400);
        } catch {
          window.alert("Select and copy the SQL text manually.");
        }
      });
    });
  }

  /* 0. Preloader (runs once per session on homepage only) */
  function initPreloader(onDone) {
    const loader = document.getElementById("vaultLoader");
    const isHome = document.body.dataset.page === "main.index";
    let navigated = false;
    try { navigated = sessionStorage.getItem("vault_navigated") === "true"; } catch {}
    document.querySelectorAll("a[href^='/']").forEach((a) => {
      a.addEventListener("click", () => {
        try { sessionStorage.setItem("vault_navigated", "true"); } catch {}
      });
    });

    const navEntries = performance.getEntriesByType?.("navigation") || [];
    const isReload = navEntries[0]?.type === "reload";

    if (!loader || !isHome || prefersReduced || !hasGSAP || (navigated && !isReload)) {
      onDone();
      return;
    }

    loader.classList.add("is-visible");
    const orangeWipe = loader.querySelector(".loader-wipe-orange");
    const pinkWipe = loader.querySelector(".loader-wipe-pink");
    const chars = loader.querySelectorAll(".loader-char, .loader-badge");
    const sub = loader.querySelector(".loader-sub");
    const finish = (() => {
      let called = false;
      return () => {
        if (called) return;
        called = true;
        loader.classList.remove("is-visible");
        document.body.dataset.vaultLoaderDone = "true";
        onDone();
      };
    })();

    // Hard safety timeout
    const timer = window.setTimeout(finish, 4200);

    const tl = gsap.timeline({
      onComplete: () => {
        window.clearTimeout(timer);
        finish();
      },
    });
    tl.from(chars, {
      scale: 0,
      rotation: () => gsap.utils.random(-22, 22),
      opacity: 0,
      duration: 0.45,
      stagger: 0.06,
      ease: "back.out(2.6)",
    })
      .from(sub, { y: 16, opacity: 0, duration: 0.35, ease: "power2.out" }, "-=0.18")
      .to([chars, sub], { opacity: 0, y: -18, duration: 0.25, ease: "power2.in" }, "+=0.25")
      .to(pinkWipe, { x: 1000, y: 1500, strokeWidth: 900, duration: 0.65, ease: "power2.inOut" }, "-=0.1")
      .to(orangeWipe, { x: -1000, y: 1500, strokeWidth: 900, duration: 0.65, ease: "power2.inOut" }, "-=0.52");
  }

  /* 1. Adjustable Sidebar: Desktop Fold/Resize + Mobile Drawer + Toggle Morph */
  function initMobileSidebar() {
    const btn = document.getElementById("mobileMenuBtn");
    const shell = document.getElementById("layoutShell");
    const sidebar = document.getElementById("appSidebar");
    const backdrop = document.getElementById("sidebarBackdrop");
    const resizer = document.getElementById("sidebarResizer");
    if (!btn || !sidebar || !backdrop || !shell) return;

    const mobileMQ = window.matchMedia("(max-width: 900px)");
    const STORAGE_COLLAPSED = "cui_sidebar_collapsed";
    const STORAGE_WIDTH = "vault_sidebar_width";
    const MIN_W = 200;
    const MAX_W = 420;

    const morphIcon = (isOpenOrExpanded) => {
      btn.classList.toggle("is-active", isOpenOrExpanded);
    };

    const setMobileOpen = (open) => {
      sidebar.classList.toggle("is-open", open);
      backdrop.classList.toggle("is-open", open);
      btn.setAttribute("aria-expanded", String(open));
      morphIcon(open);
    };

    const setDesktopCollapsed = (collapsed, persist = true) => {
      shell.classList.toggle("is-sidebar-collapsed", collapsed);
      btn.setAttribute("aria-expanded", String(!collapsed));
      morphIcon(!collapsed);
      if (persist) {
        try { localStorage.setItem(STORAGE_COLLAPSED, collapsed ? "1" : "0"); } catch {}
      }
    };

    const applyWidth = (px) => {
      const clamped = Math.max(MIN_W, Math.min(MAX_W, Math.round(px)));
      document.documentElement.style.setProperty("--sidebar-w", `${clamped}px`);
      return clamped;
    };

    // Restore persisted width and collapsed state on load
    try {
      const savedW = parseInt(localStorage.getItem(STORAGE_WIDTH) || "", 10);
      if (!Number.isNaN(savedW) && savedW >= MIN_W && savedW <= MAX_W) {
        applyWidth(savedW);
      }
      if (!mobileMQ.matches) {
        const saved = localStorage.getItem(STORAGE_COLLAPSED);
        const savedCollapsed = saved === null ? true : saved === "1";
        setDesktopCollapsed(savedCollapsed, false);
      } else {
        shell.classList.remove("is-sidebar-collapsed");
        btn.setAttribute("aria-expanded", "false");
        morphIcon(false);
      }
    } catch {}

    btn.addEventListener("click", () => {
      if (mobileMQ.matches) {
        setMobileOpen(!sidebar.classList.contains("is-open"));
      } else {
        setDesktopCollapsed(!shell.classList.contains("is-sidebar-collapsed"));
      }
    });

    backdrop.addEventListener("click", () => setMobileOpen(false));
    document.addEventListener("keydown", (e) => {
      if (e.key === "Escape" && sidebar.classList.contains("is-open")) setMobileOpen(false);
    });

    mobileMQ.addEventListener("change", () => {
      if (mobileMQ.matches) {
        shell.classList.remove("is-sidebar-collapsed");
        setMobileOpen(false);
      } else {
        sidebar.classList.remove("is-open");
        backdrop.classList.remove("is-open");
        let savedCollapsed = true;
        try {
          const saved = localStorage.getItem(STORAGE_COLLAPSED);
          savedCollapsed = saved === null ? true : saved === "1";
        } catch {}
        setDesktopCollapsed(savedCollapsed, false);
      }
    });

    // Drag-to-resize on desktop
    if (resizer) {
      let dragging = false;

      const onMove = (e) => {
        if (!dragging) return;
        applyWidth(e.clientX);
      };

      const onUp = () => {
        if (!dragging) return;
        dragging = false;
        shell.classList.remove("is-resizing");
        document.removeEventListener("mousemove", onMove);
        document.removeEventListener("mouseup", onUp);
        const currentPx = sidebar.getBoundingClientRect().width;
        try { localStorage.setItem(STORAGE_WIDTH, String(Math.round(currentPx))); } catch {}
      };

      resizer.addEventListener("mousedown", (e) => {
        if (mobileMQ.matches || shell.classList.contains("is-sidebar-collapsed")) return;
        e.preventDefault();
        dragging = true;
        shell.classList.add("is-resizing");
        document.addEventListener("mousemove", onMove);
        document.addEventListener("mouseup", onUp);
      });

      resizer.addEventListener("dblclick", () => {
        document.documentElement.style.removeProperty("--sidebar-w");
        try { localStorage.removeItem(STORAGE_WIDTH); } catch {}
      });
    }
  }

  /* 2. Sidebar Nav Pill Scribble Brush Hover */
  function initNavScribbles() {
    if (!hasGSAP || prefersReduced) return;
    document.querySelectorAll(".navbar-link-btn").forEach((pill) => {
      const path = pill.querySelector(".scribble-path");
      if (!path) return;
      const len = path.getTotalLength ? path.getTotalLength() : 220;
      gsap.set(path, { strokeDasharray: len, strokeDashoffset: len, attr: { "stroke-width": 0 } });
      const tl = gsap.timeline({ paused: true }).to(path, {
        strokeDashoffset: 0,
        attr: { "stroke-width": 26 },
        duration: 0.42,
        ease: "power1.inOut",
      });
      pill.addEventListener("mouseenter", () => tl.timeScale(1).play());
      pill.addEventListener("mouseleave", () => tl.timeScale(1.45).reverse());
    });
  }

  /* 3. Magnetic CTA Buttons & Arrow Kick */
  function initCTAButtons() {
    if (!hasGSAP || prefersReduced || isTouch) return;
    document.querySelectorAll(".cta-btn").forEach((btn) => {
      const arrow = btn.querySelector(".cta-btn-arrow");
      const text = btn.querySelector(".cta-text");
      const xTo = gsap.quickTo(btn, "x", { duration: 0.3, ease: "power2.out" });
      const yTo = gsap.quickTo(btn, "y", { duration: 0.3, ease: "power2.out" });

      btn.addEventListener("mousemove", (e) => {
        const rect = btn.getBoundingClientRect();
        const dx = e.clientX - (rect.left + rect.width / 2);
        const dy = e.clientY - (rect.top + rect.height / 2);
        xTo(dx * 0.22);
        yTo(dy * 0.22);
        if (text) gsap.to(text, { x: dx * 0.08, y: dy * 0.08, duration: 0.25, overwrite: "auto" });
        if (arrow) gsap.to(arrow, { x: dx * 0.08, y: dy * 0.08, duration: 0.25, overwrite: "auto" });
      });

      btn.addEventListener("mouseenter", () => {
        if (arrow) {
          gsap.fromTo(arrow, { rotation: -24 }, { rotation: 0, duration: 0.42, ease: "back.out(2.5)" });
        }
      });

      btn.addEventListener("mouseleave", () => {
        gsap.to(btn, { x: 0, y: 0, duration: 0.7, ease: "elastic.out(1.1, 0.4)", overwrite: "auto" });
        if (text) gsap.to(text, { x: 0, y: 0, duration: 0.65, ease: "elastic.out(1.1, 0.4)", overwrite: "auto" });
        if (arrow) gsap.to(arrow, { x: 0, y: 0, rotation: 0, duration: 0.65, ease: "elastic.out(1.1, 0.4)", overwrite: "auto" });
      });
    });
  }

  /* 4. Fullscreen Contact / Stash Info Modal (Orange Scribble Wipe) */
  function initContactModal() {
    const modal = document.getElementById("contactModal");
    const closeBtn = document.getElementById("closeContactBtn");
    const wipePath = modal?.querySelector(".contact-wipe-path");
    const triggers = document.querySelectorAll("[data-contact-trigger]");
    if (!modal || !triggers.length) return;

    const lines = modal.querySelectorAll(".contact-line > span");
    const rightItems = modal.querySelectorAll(".contact-info-block, .contact-para, .contact-social, .contact-cats-corner");

    const open = () => {
      modal.classList.add("is-active");
      document.body.classList.add("modal-open");
      if (!hasGSAP || prefersReduced) {
        if (wipePath) wipePath.setAttribute("stroke-width", "1600");
        return;
      }
      gsap.killTweensOf([wipePath, lines, rightItems]);
      const tl = gsap.timeline();
      if (wipePath) {
        tl.fromTo(wipePath, { attr: { "stroke-width": 0 } }, { attr: { "stroke-width": 1650 }, duration: 0.72, ease: "power2.inOut" });
      }
      tl.fromTo(lines, { yPercent: 115, opacity: 0 }, { yPercent: 0, opacity: 1, duration: 0.52, stagger: 0.06, ease: "back.out(1.6)" }, "-=0.35")
        .fromTo(rightItems, { y: 24, opacity: 0 }, { y: 0, opacity: 1, duration: 0.42, stagger: 0.05, ease: "power2.out" }, "-=0.38");
    };

    const close = () => {
      if (!modal.classList.contains("is-active")) return;
      if (!hasGSAP || prefersReduced) {
        modal.classList.remove("is-active");
        document.body.classList.remove("modal-open");
        return;
      }
      const tl = gsap.timeline({
        onComplete: () => {
          modal.classList.remove("is-active");
          document.body.classList.remove("modal-open");
        },
      });
      tl.to([lines, rightItems], { opacity: 0, y: -12, duration: 0.2, ease: "power2.in" });
      if (wipePath) {
        tl.to(wipePath, { attr: { "stroke-width": 0 }, duration: 0.42, ease: "power2.in" }, "-=0.08");
      }
    };

    triggers.forEach((t) => t.addEventListener("click", (e) => { e.preventDefault(); open(); }));
    closeBtn?.addEventListener("click", close);
    document.addEventListener("keydown", (e) => { if (e.key === "Escape") close(); });
  }

  /* 5. Hero Entrance & Curved Marquee Loop */
  function initHero() {
    const hero = document.querySelector(".section-hero");
    if (!hero) return;

    const marqueeTP = document.getElementById("vaultMarqueeTP");
    if (marqueeTP && hasGSAP && !prefersReduced) {
      let offset = 0;
      const speed = 0.65;
      gsap.ticker.add(() => {
        offset -= speed;
        if (offset < -1300) offset = 0;
        marqueeTP.setAttribute("startOffset", String(offset));
      });
    }

    if (!hasGSAP || prefersReduced) return;
    const h1 = hero.querySelector(".heading");
    const pills = hero.querySelectorAll(".hero-pill");
    const loops = hero.querySelectorAll(".hero-loop-path");

    const tl = gsap.timeline();
    if (h1) tl.from(h1, { y: 42, opacity: 0, duration: 0.72, ease: "back.out(1.5)" });
    if (pills.length) tl.from(pills, { scale: 0.35, opacity: 0, duration: 0.48, stagger: 0.08, ease: "back.out(2.4)" }, "-=0.38");
    loops.forEach((loop) => {
      const len = loop.getTotalLength ? loop.getTotalLength() : 900;
      gsap.set(loop, { strokeDasharray: len, strokeDashoffset: len });
      tl.to(loop, { strokeDashoffset: 0, duration: 1.1, ease: "power2.out" }, "-=0.5");
    });
  }

  /* 6. About Character Color Reveal + 3 Orange Pills */
  function initAboutReveal() {
    const section = document.getElementById("aboutSection");
    const para = document.getElementById("aboutPara");
    if (!section || !para) return;
    const pills = section.querySelectorAll(".about-pill");

    if (!hasGSAP || prefersReduced || typeof window.ScrollTrigger === "undefined") {
      para.style.color = "#000000";
      return;
    }

    // Split text into spans safely (preserving spaces)
    const text = (para.textContent || "").trim();
    para.textContent = "";
    const chars = [];
    text.split(" ").forEach((word, wi, arr) => {
      const wordWrap = document.createElement("span");
      wordWrap.style.display = "inline-block";
      wordWrap.style.whiteSpace = "nowrap";
      for (const ch of word) {
        const s = document.createElement("span");
        s.className = "about-char";
        s.textContent = ch;
        wordWrap.appendChild(s);
        chars.push(s);
      }
      para.appendChild(wordWrap);
      if (wi < arr.length - 1) para.appendChild(document.createTextNode(" "));
    });

    gsap.set(pills, { opacity: 0, scale: 0.5, y: 18 });

    // Normalize timeline to 0..1 so pill pop triggers align strictly after each line turns black
    const charStep = 1 / Math.max(1, chars.length);
    const charDur = charStep * 3;

    const tl = gsap.timeline({
      scrollTrigger: {
        trigger: section,
        start: "top 72%",
        end: "bottom 38%",
        scrub: 0.65,
      },
    });
    tl.to(chars, { color: "#000000", stagger: charStep, duration: charDur, ease: "none" }, 0);

    // Pop each pill strictly after scroll passes its line (top -> mid -> bottom)
    const pillAt = [0.35, 0.72, 1.0];
    pills.forEach((pill, i) => {
      tl.to(pill, { opacity: 1, scale: 1, y: 0, duration: 0.12, ease: "back.out(2.2)" }, pillAt[i] ?? 1.0);
    });
  }

  /* 6b. Projects-End Black Pills Pop as You Scroll Past Each Line */
  function initProjectsEndPills() {
    const endBlock = document.querySelector(".projects-end");
    if (!endBlock) return;
    const pills = endBlock.querySelectorAll(".projects-pill");
    if (!pills.length || !hasGSAP || prefersReduced || typeof window.ScrollTrigger === "undefined") return;

    gsap.set(pills, { opacity: 0, scale: 0.5, y: 18 });
    const tl = gsap.timeline({
      scrollTrigger: {
        trigger: endBlock,
        start: "top 68%",
        end: "bottom 48%",
        scrub: 0.55,
      },
    });
    const pillAt = [0.22, 0.55, 0.88];
    pills.forEach((pill, i) => {
      tl.to(pill, { opacity: 1, scale: 1, y: 0, duration: 0.16, ease: "back.out(2.2)" }, pillAt[i] ?? 0.88);
    });
  }

  /* 7. Bidirectional Showcase Slider (All 10 Tables, Velocity + Center Scale) */
  function initShowcaseSlider() {
    const slider = document.getElementById("showcaseSlider");
    if (!slider || prefersReduced) return;

    const originals = Array.from(slider.children);
    originals.forEach((node) => {
      const clone = node.cloneNode(true);
      clone.setAttribute("aria-hidden", "true");
      slider.appendChild(clone);
    });

    let x = 0;
    let dir = -1;
    let lastScroll = window.scrollY;
    let velBoost = 0;

    window.addEventListener("scroll", () => {
      const now = window.scrollY;
      const delta = now - lastScroll;
      lastScroll = now;
      if (Math.abs(delta) > 1) {
        dir = delta > 0 ? -1 : 1;
        velBoost = Math.min(Math.abs(delta) * 0.16, 7);
      }
    }, { passive: true });

    const slides = Array.from(slider.children);
    const tick = () => {
      const halfW = slider.scrollWidth / 2;
      if (halfW <= 0) return;
      x += dir * (0.7 + velBoost);
      velBoost *= 0.91;
      if (x <= -halfW) x += halfW;
      if (x >= 0) x -= halfW;
      slider.style.transform = `translate3d(${x}px, 0, 0)`;

      // Center-proximity inverse scale depth (Two26 signature!)
      const center = window.innerWidth / 2;
      for (let i = 0; i < slides.length; i++) {
        const rect = slides[i].getBoundingClientRect();
        if (rect.right < -60 || rect.left > window.innerWidth + 60) continue;
        const dist = Math.abs(rect.left + rect.width / 2 - center);
        const t = Math.min(dist / (window.innerWidth * 0.65), 1);
        const scale = 0.94 + t * 0.06;
        slides[i].style.transform = `scale(${scale.toFixed(3)})`;
      }
    };

    if (hasGSAP) {
      gsap.ticker.add(tick);
    } else {
      const raf = () => { tick(); window.requestAnimationFrame(raf); };
      window.requestAnimationFrame(raf);
    }
  }

  /* 8. Featured Module Card Brush-Stroke Hover Reveal */
  function initProjectCards() {
    if (!hasGSAP || prefersReduced) return;
    document.querySelectorAll(".project-card").forEach((card) => {
      const path = card.querySelector(".brush-path");
      if (!path) return;
      const len = path.getTotalLength ? path.getTotalLength() : 2800;
      gsap.set(path, { strokeDasharray: len, strokeDashoffset: len, attr: { "stroke-width": 0 } });
      const tl = gsap.timeline({ paused: true }).to(path, {
        strokeDashoffset: 0,
        attr: { "stroke-width": 1150 },
        duration: 0.78,
        ease: "power1.inOut",
      });
      card.addEventListener("mouseenter", () => tl.timeScale(1).play());
      card.addEventListener("mouseleave", () => tl.timeScale(1.4).reverse());
    });
  }

  /* 9. Stacked Testimonials Deck + Custom Cursor Arrow */
  function initTestimonialsDeck() {
    const deck = document.getElementById("testimonialDeck");
    if (!deck) return;
    const cards = Array.from(deck.querySelectorAll(".testimonial-item"));
    const ticksWrap = document.getElementById("testimonialTicks");
    const cursorArrow = document.getElementById("testimonialCursorArrow");
    if (!cards.length) return;

    const tilts = [-6.5, 5.5, -4.5, 7, -6];
    let active = 0;
    let animating = false;

    const ticks = [];
    if (ticksWrap) {
      cards.forEach((_, i) => {
        const d = document.createElement("div");
        d.className = "side-tick" + (i === 0 ? " is-active" : "");
        ticksWrap.appendChild(d);
        ticks.push(d);
      });
    }

    const layout = (animate = true) => {
      cards.forEach((card, i) => {
        const rel = (i - active + cards.length) % cards.length;
        const z = cards.length - rel;
        const rot = rel === 0 ? 0 : tilts[i % tilts.length];
        const yOff = rel * 4;
        const scale = 1 - rel * 0.025;
        card.style.zIndex = String(z);
        if (hasGSAP && animate && !prefersReduced) {
          gsap.to(card, { rotation: rot, y: yOff, scale, duration: 0.45, ease: "back.out(1.6)" });
        } else {
          card.style.transform = `translateY(${yOff}px) rotate(${rot}deg) scale(${scale})`;
        }
      });
      ticks.forEach((t, i) => t.classList.toggle("is-active", i === active));
    };

    const step = (dir) => {
      if (animating) return;
      animating = true;
      const leaving = cards[active];
      active = (active + dir + cards.length) % cards.length;
      if (hasGSAP && !prefersReduced) {
        gsap.to(leaving, {
          yPercent: dir > 0 ? -115 : 115,
          rotation: dir > 0 ? -9 : 9,
          opacity: 0.4,
          duration: 0.3,
          ease: "power2.in",
          onComplete: () => {
            layout(true);
            gsap.to(leaving, { yPercent: 0, opacity: 1, duration: 0.38, ease: "power2.out" });
            animating = false;
          },
        });
      } else {
        layout(false);
        animating = false;
      }
    };

    layout(false);

    deck.addEventListener("click", (e) => {
      const rect = deck.getBoundingClientRect();
      const topHalf = e.clientY - rect.top < rect.height / 2;
      step(topHalf ? 1 : -1);
    });

    if (cursorArrow && !isTouch) {
      deck.addEventListener("mouseenter", () => { cursorArrow.style.opacity = "1"; });
      deck.addEventListener("mouseleave", () => { cursorArrow.style.opacity = "0"; });
      deck.addEventListener("mousemove", (e) => {
        const rect = deck.getBoundingClientRect();
        const x = e.clientX - rect.left;
        const y = e.clientY - rect.top;
        cursorArrow.style.left = `${x}px`;
        cursorArrow.style.top = `${y}px`;
        const svg = cursorArrow.querySelector("svg");
        if (svg) svg.style.transform = y < rect.height / 2 ? "rotate(0deg)" : "rotate(180deg)";
      });
    }

    let touchY = null;
    deck.addEventListener("touchstart", (e) => { touchY = e.touches[0].clientY; }, { passive: true });
    deck.addEventListener("touchend", (e) => {
      if (touchY === null) return;
      const dy = touchY - e.changedTouches[0].clientY;
      touchY = null;
      if (Math.abs(dy) > 32) step(dy > 0 ? 1 : -1);
    }, { passive: true });
  }

  /* 10. Speech-Bubble FAQ Accordion (all closed by default; toggle on click) */
  function initFAQ() {
    const accordion = document.getElementById("faqAccordion");
    if (!accordion) return;
    const items = Array.from(accordion.querySelectorAll(".faq-item"));
    items.forEach((item) => {
      const btn = item.querySelector(".question-block");
      if (!btn) return;
      btn.addEventListener("click", () => {
        const shouldOpen = !item.classList.contains("is-open");
        items.forEach((other) => {
          const isTarget = shouldOpen && other === item;
          other.classList.toggle("is-open", isTarget);
          other.querySelector(".question-block")?.setAttribute("aria-expanded", String(isTarget));
        });
      });
    });
  }

  /* 11. Kinetic Per-Character Link Hover */
  function initKineticLinks() {
    if (!hasGSAP || prefersReduced || isTouch) return;
    document.querySelectorAll(".kinetic-link").forEach((link) => {
      if (link.children.length > 0) return;
      const text = link.textContent || "";
      link.textContent = "";
      const chars = [];
      for (const ch of text) {
        const s = document.createElement("span");
        s.className = "k-char";
        s.textContent = ch === " " ? "\u00A0" : ch;
        link.appendChild(s);
        chars.push(s);
      }
      link.addEventListener("mouseenter", () => {
        gsap.to(chars, {
          scale: 1.16,
          rotation: () => gsap.utils.random(-7, 7),
          duration: 0.25,
          stagger: 0.018,
          ease: "back.out(2)",
          yoyo: true,
          repeat: 1,
        });
      });
    });
  }

  /* 12. Wolff Olins Elastic Footer Wordmark Stretch */
  function initFooterElastic() {
    const btm = document.getElementById("footerElastic");
    if (!btm || !hasGSAP || prefersReduced || typeof window.ScrollTrigger === "undefined") return;
    gsap.fromTo(
      btm,
      { scaleY: 0.45 },
      {
        scaleY: 1,
        duration: 1.25,
        ease: "elastic.out(1.2, 0.35)",
        scrollTrigger: {
          trigger: btm,
          start: "top 95%",
          once: true,
        },
      }
    );
  }

  /* 13. Interactive Visual Query Tracer (Searchable Comboboxes + Live JOIN Flow) */
  function initQueryTracer() {
    const section = document.getElementById("queryTracer");
    if (!section) return;

    const combos = Array.from(section.querySelectorAll(".tracer-combo"));
    const resetBtn = document.getElementById("trResetBtn");
    const matchCountEl = document.getElementById("tracerMatchCount");
    const baseCountEl = document.getElementById("trBaseCount");
    const outputCountEl = document.getElementById("trOutputCount");
    const tbody = document.getElementById("trResultsBody");

    const escapeHtml = (str) =>
      String(str ?? "")
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;");

    const closeAllMenus = (except = null) => {
      combos.forEach((c) => {
        if (c !== except) c.classList.remove("is-open");
      });
    };

    const renderTrace = (data) => {
      if (matchCountEl) matchCountEl.textContent = String(data.total_matched);
      if (baseCountEl) baseCountEl.textContent = `${data.total_papers} rows`;
      if (outputCountEl) outputCountEl.textContent = String(data.total_matched);

      (data.steps || []).forEach((step, idx) => {
        const conn = section.querySelector(`.tracer-connector[data-step-idx="${idx}"]`);
        const node = section.querySelector(`.tracer-node[data-step-idx="${idx}"]`);
        if (conn) conn.classList.toggle("is-active", Boolean(step.active));
        if (node) {
          node.classList.toggle("is-active", Boolean(step.active));
          const tag = node.querySelector(".tracer-node-tag");
          const val = node.querySelector(".tracer-node-value");
          const cnt = node.querySelector(".tracer-node-count");
          if (tag) tag.textContent = step.active ? "FILTERED" : "JOIN";
          if (val) {
            val.textContent = step.selected;
            val.title = step.selected;
          }
          if (cnt) cnt.textContent = `${step.count_after} left`;
        }
      });

      if (tbody) {
        if (!data.rows || data.rows.length === 0) {
          tbody.innerHTML = '<tr><td colspan="7" class="empty-cell">No papers match those filters. Try clearing one!</td></tr>';
        } else {
          tbody.innerHTML = data.rows
            .map(
              (r) => `<tr>
                <td>${escapeHtml(r.paper_title)}</td>
                <td>${escapeHtml(r.course_code)}</td>
                <td>${escapeHtml(r.instructor_name)}</td>
                <td>${escapeHtml(r.campus_name)}</td>
                <td>${escapeHtml(r.batch_code)}</td>
                <td>${escapeHtml(r.exam_label)}</td>
                <td>${r.view_url ? `<a href="${escapeHtml(r.view_url)}" target="_blank" rel="noopener" class="btn-mini">View PDF</a>` : ""}</td>
              </tr>`
            )
            .join("");
        }
      }
    };

    const runTrace = async () => {
      const params = new URLSearchParams();
      combos.forEach((combo) => {
        const param = combo.dataset.param;
        const input = combo.querySelector(".tracer-combo-input");
        const id = input?.dataset.selectedId || "";
        if (param && id) params.set(param, id);
      });

      section.classList.add("is-loading");
      try {
        const res = await fetch(`/api/query-trace?${params.toString()}`);
        if (res.ok) renderTrace(await res.json());
      } finally {
        section.classList.remove("is-loading");
      }
    };

    combos.forEach((combo) => {
      const input = combo.querySelector(".tracer-combo-input");
      const clearBtn = combo.querySelector(".tracer-combo-clear");
      const menu = combo.querySelector(".tracer-combo-menu");
      if (!input || !menu) return;

      let options = [];
      try {
        options = JSON.parse(combo.dataset.options || "[]");
      } catch {
        options = [];
      }

      const syncClearBtn = () => {
        const hasVal = Boolean(input.dataset.selectedId || input.value.trim());
        clearBtn?.classList.toggle("is-visible", hasVal);
      };

      const renderMenu = (query = "") => {
        const q = query.trim().toLowerCase();
        const filtered = q
          ? options.filter((o) => String(o.label).toLowerCase().includes(q))
          : options;
        const visible = filtered.slice(0, 60);
        const selectedId = String(input.dataset.selectedId || "");

        if (!visible.length) {
          menu.innerHTML = '<div class="tracer-combo-empty">No matches</div>';
          return;
        }

        menu.innerHTML = visible
          .map(
            (o) => `<button type="button" class="tracer-combo-opt ${String(o.id) === selectedId ? "is-selected" : ""}" data-id="${escapeHtml(o.id)}" data-label="${escapeHtml(o.label)}" role="option">${escapeHtml(o.label)}</button>`
          )
          .join("");
      };

      const selectOption = (id, label) => {
        input.dataset.selectedId = id ? String(id) : "";
        input.value = label || "";
        combo.classList.remove("is-open");
        syncClearBtn();
        runTrace();
      };

      input.addEventListener("focus", () => {
        closeAllMenus(combo);
        renderMenu("");
        combo.classList.add("is-open");
      });

      input.addEventListener("input", () => {
        if (!combo.classList.contains("is-open")) combo.classList.add("is-open");
        if (!input.value.trim() && input.dataset.selectedId) {
          input.dataset.selectedId = "";
          runTrace();
        }
        syncClearBtn();
        renderMenu(input.value);
      });

      input.addEventListener("keydown", (e) => {
        if (e.key === "Escape") {
          combo.classList.remove("is-open");
          input.blur();
        } else if (e.key === "Enter") {
          const first = menu.querySelector(".tracer-combo-opt");
          if (first) {
            e.preventDefault();
            selectOption(first.dataset.id, first.dataset.label);
          }
        }
      });

      menu.addEventListener("mousedown", (e) => {
        const opt = e.target.closest(".tracer-combo-opt");
        if (!opt) return;
        e.preventDefault();
        selectOption(opt.dataset.id, opt.dataset.label);
      });

      clearBtn?.addEventListener("click", (e) => {
        e.stopPropagation();
        selectOption("", "");
      });

      syncClearBtn();
    });

    document.addEventListener("click", (e) => {
      if (!e.target.closest(".tracer-combo")) closeAllMenus();
    });

    resetBtn?.addEventListener("click", () => {
      combos.forEach((combo) => {
        const input = combo.querySelector(".tracer-combo-input");
        const clearBtn = combo.querySelector(".tracer-combo-clear");
        if (input) {
          input.value = "";
          input.dataset.selectedId = "";
        }
        clearBtn?.classList.remove("is-visible");
      });
      closeAllMenus();
      runTrace();
    });
  }

  document.addEventListener("DOMContentLoaded", () => {
    initDropGuards();
    initDeleteConfirm();
    initCopyButtons();
    initMobileSidebar();
    initNavScribbles();
    initCTAButtons();
    initContactModal();
    initQueryTracer();
    initAboutReveal();
    initProjectsEndPills();
    initShowcaseSlider();
    initProjectCards();
    initTestimonialsDeck();
    initFAQ();
    initKineticLinks();
    initFooterElastic();
    initPreloader(initHero);
  });
})();
