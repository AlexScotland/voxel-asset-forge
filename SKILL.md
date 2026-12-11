---
name: voxel-asset-forge
description: Forge and self-validate voxel character, accessory and animation JSON assets for the Shift rideshare game - emitter -> gates -> headless Unity capture -> sheet inspection -> iterate. Use when an agent must batch-produce or tune voxel cast/accessory/anim assets and verify them without a human.
homepage: https://github.com/AlexScotland/voxel-asset-forge
---

# Voxel asset forge

The Shift project (Unity 6, repo `Rideshare`) generates its whole voxel cast from
Python emitters: `tools/make_character_jsons.py` (characters + packs),
`tools/make_anims.py` (walk/wave/dance/panic clips), `tools/make_accessories.py`
(hats/glasses/back). Assets are JSON under `Assets/Resources/`; the in-browser
`tools/character_designer.html` is the human-facing editor (no browser exists in
the agent container, so visual iteration happens through headless capture).

## The loop

1. **Edit the emitter** (not the JSON) - JSON is generated output, never hand-edited.
2. **Forge + gates**: `scripts/forge.sh <repo> [capture]` runs all emitters and
   every gate; any gate failure exits non-zero.
3. **See it**: with `capture`, it boots the headless editor (see the
   `unity-headless-capture` skill), tiles frames into a contact sheet and prints
   the path. LOOK at the sheet - pixels over assumptions.
4. **Iterate**: silhouette read (heads bare? hats seated on sockets? gaps?), then
   back to 1. Commit only with all gates green; push branch with
   `--force-with-lease=feat/<branch>:<remote-tip>` where remote tip is verified
   via `git ls-remote` first.

## Gates (all must pass, exit 0)

- `python3 tools/check_character.py Assets/Resources/characters/*.json` - schema, sockets, palette
- `python3 tools/check_joint_gaps.py` - 0 gaps between limb segments
- `python3 tools/check_anim.py`, `python3 tools/check_accessories.py`
- `python3 tools/balance_check.py <each changed .cs>`
- `python3 validate_scene.py` - scene YAML only via `gen_scene.py`

## Traps

- An emitter SyntaxError/exception used to be swallowed by `>/dev/null` redirects:
  always check the emitter's own stdout ("wrote ...") and exit code, never assume
  regeneration happened.
- Headless capture needs one editor per project: `pkill -9 -x Unity` +
  `pkill -9 -f "Unity.Licensing[.]Client"` + `rm Temp/UnityLockfile*` before boot;
  after a kill -9 the first launch stalls on the root-warning dialog - click
  (123, 63) on Xvfb `:99` or play mode never starts.
- Body proportions (`body.height/weight`) scale the whole rig from y=0: feet stay
  planted; height is Y-only, weight is X/Z girth.
- Hats are accessories (`Assets/Resources/accessories/<name>.json`, category
  matched to a character socket), never baked body parts.
