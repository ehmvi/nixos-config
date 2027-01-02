---
name: remotion-video-polish
description: Craft, anti-slop visual standards, and verification loop for the user's Remotion video repos (such as my-video). Use when designing scenes, typography, motion timing, or auditing Remotion compositions before rendering.
---

# Remotion Video Polish

Complements repo-level `remotion-*` technical skills (`skills-lock.json`) with visual craft, pacing, and deterministic checks so videos never look like generic AI-generated motion slop.

## Anti-Slop Visual Rules

1. **Deliberate aesthetic, not default AI neon:**
   - Stick to a tight palette (1 dark/light base surface, 1 muted secondary surface, 1 sharp accent, 1 high-contrast text color). No random purple-blue glows, glassmorphism soup, or rainbow gradients unless explicitly requested.
   - Establish clear typography hierarchy (max 2 font families; crisp display weight vs. readable body/mono).
2. **Restrained, physical motion:**
   - Avoid linear mechanical movement and avoid bouncing *every* element.
   - Give each scene 1 clear focal motion (e.g., spring entrance with crisp damping, intentional hold/beat for reading, clean exit).
   - Respect reading speed: if a viewer cannot read a caption or stat comfortably in real time, cut words or extend duration.
3. **Layout & safe margins:**
   - Keep text and key UI elements inside safe margins (especially for 9:16 shorts/reels where platform overlays cover top/bottom/right edges).
   - One idea per beat; cut clutter instead of shrinking font sizes.

## Verification Loop (Before Calling Done)

1. **Static checks:** Run `npm run lint` (`eslint src && tsc`) and verify zero warnings/errors.
2. **Bundle check:** Run `npm run build` (`remotion bundle`) to confirm assets, fonts, and media paths resolve cleanly.
3. **Visual frame audit:** Render 3–5 representative still frames (opening beat, dense mid-scene, transition, outro) using `npx remotion still` and inspect the images directly for clipping, overlap, contrast, or awkward mid-transition states.
4. **Heavy renders:** Keep local MacBook (`sommei`) iterations on short clips or stills; offload full high-res/long renders to `games` when practical.
