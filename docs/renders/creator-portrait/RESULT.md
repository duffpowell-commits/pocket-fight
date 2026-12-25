# Wildmade — creation-only Look #6 receipt

Dispatch: Torque / Duff Option A, Dec 25, 2026. Pinned parent:
`3d73aff249e0fe3287e5053c2f9cd65afa9ea310`.
Source archive verified against every pinned Git blob (387) and base tree
`ebab37ddb86c2245ed968d5132405dc2cb2e03a8`.

- Round / Leggy = fur, Bean = feathers, Slink = scales. Existing tails,
  horns, spikes, fins, belly and face use their part material; wings follow the
  lead color with glass panes; gold only on dissimilar-material attachments.
- `Look` owns the creator's flat two-tone ink, stipple, brush marks, iris, glass
  and gold. The old procedural silhouettes and selected parts are unchanged.
  `MonsterView.creation_look` defaults off everywhere except the creator.
- Only the creator adapts portrait: centered preview, four columns of fully
  readable tabs, scrollable choices and fixed action buttons. Wide layout remains.
- No save schema, fight rules, numbers, 3D assets, Crownback motion, release or
  signing changes.
- Native Godot 4.8 renderer, 390×844: title → NEW MONSTER, MOVE, DESCRIBE,
  COLOR after PLUM recolor, SURPRISE, UNDO, name and save; 14 tab targets, huge
  text + left handed, all 60 existing visual part/palette options. Actual native
  screenshots reproduced by `tools/creator_look_check.gd` (now invoked by the
  existing autoplay runner); not generated artwork. The old creator wiring
  failed the new style, tab bounds and centering assertions.
- Physical Android/iOS, Safari and phone FPS are untested in this session.
  The local software rasterizer is not representative of mobile performance.
  Exact-head CI and independent Codex review are required; no merge authority.

## Correction pass — Codex review 6509689923

Parent of this correction: `ee21853707d5aa021aba083f14fc033dbaa46216`.
No changes to rules, save schema, part sets, look palette, fight or Crownback motion.

- Gold back-spike joins are queued after the body fill but before foreground ears
  and head, so their occlusion follows the actual silhouette. Bean / Spikes /
  CHUB 0% / HEAD 100% / Bold / flat snout / no marks: old head painted 24 head
  pixels gold; corrected renderer paints zero, and exposed spikes retain gold
  (13 detected gold pixels). Test compares actual styled render against the same
  frozen design without spikes.
- Creator framing reserves the unchanged Climb motion envelope and ink margin
  without changing its trajectory or duration, keeping one stable scale/anchor.
  Bean / Long ears / no top or back / Bold / SIZE+HEAD 100% / LEGS+CHUB 0%:
  old head ink reached y=0; corrected apex ink bounds y=82..327 inside the
  preview y=52..354.2, including the shadow. Actual MOVE -> CLIMB tap, then
  deterministic peak, measured against the same live UI with creature hidden.
- At 390x844 all ten color chips fit, including huge text. At 390x650 upright
  (e.g. constrained browser height), huge text and left-handed mode create
  genuine overflow. A real screen-touch swipe increases ScrollContainer offset
  and reveals initially clipped EMBER; a real screen-touch tap activates it and
  recolors the styled preview. Restores 390x844 afterwards.
- The two visual regressions fail on the reviewed head and pass on corrected
  code. Native input/renderer evidence, not a physical device or Safari test.

## Native portrait captures (current corrected tree)
dddae7513a6d792245c093d3c6ce742063d1c195b612e6e2bf4c7dcdca06bc85  creation_climb_apex.png
5e2165ea51904e60e1e29cb99e47a52584ec0e26a03510b8b992ee372ac3826e  creation_color.png
d71575a5876b2f32c8726b6895519da21abf0f67f849293c0d56c4deed45100a  creation_describe.png
95c58ed33ec30b9f7afcbeaccae6898dce98533ec525ed61e9fac5076e20029c  creation_move.png
f8a8ea3270290efa33369b46f6e66f3e99037abb37f92f4300fba3fd873ea9a8  creation_open.png
ab74040b50d56c7dda5f567099580de141acace8502c29230f7b4117e1919595  creation_scrolled_choice.png
10b72ca87a0ea1c0360cc3312f4c4a09e2bf792e4b43a7bc3c4578bec6dd93df  creation_spike_occlusion.png
a9cf9b19606ebf86a913bbc63a0f4a5398b6e1a69ab1285674b4963087c1462f  creation_surprise.png
