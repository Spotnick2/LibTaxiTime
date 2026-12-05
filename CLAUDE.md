# CLAUDE.md

Guidance for Claude Code in this repository. The shared rules for every project under
`C:\Projects\WoW` are in `..\CLAUDE.md`; the embedded-library rules this repo follows are
`C:\Projects\WoW\References\Docs\EMBEDDED-LIBRARIES.md` (read it before changing anything that
loads).

## What this is

**LibTaxiTime-1.0**, an embedded LibStub library for **WoW: Forever 1.60.1** (Lua 5.1): how long
a flight-master flight takes, and where the one in the air is. Single owner (Spotnick). Public,
MIT. Consumers: **GlassPanel**'s Flight plugin (`..\GlassPanel\Plugins\Flight`, the pilot: its
CI asserts what its zip holds) and **Glass Unit Frames**' flight bar (GUF #148/#153). Born from
GlassPanel #124 / PR #125, where the timing was built and reviewed (Codex).

## Files

- `LibTaxiTime-1.0.xml`: the entry point. `LibStub\LibStub.lua`, `LibTaxiTime.lua`, `Routes.lua`.
  No TOC: the library is never packaged on its own.
- `LibTaxiTime.lua`: the tracker and the API. **Claims the version** (`MAJOR, MINOR`). Its header
  is the reference for the timing rules and the API.
- `Routes.lua`: **generated**, never edited. The flown length of every flight path in yards,
  `lib.YARDS["from>to"]` (TaxiNodes ids), and every flight point, `lib.NODES[id]` (MINOR 3), both
  filled in place. Installs only for its own MINOR, once.
- `Tools/taxi_routes.py`: the generator (standard library only). Reads
  `..\References\Forever\db\forever-taxi{path,pathnode,nodes}-<build>.csv` (wago.tools exports,
  product `wow_classic_beta`) and takes MINOR from `LibTaxiTime.lua`. Boats and zeppelins (stops,
  flags, continent changes) are left out, and so are the nodes the world map doesn't list (below).
  `--check` compares without writing.
- `Tools/deploy.ps1 -Addon <Name>`: a dev copy into `<AddOns>\<Name>\Libs\LibTaxiTime-1.0`.
- `tests/`: plain Lua 5.1 (`harness.lua` is the client: strict globals, stubs from the dump),
  `pwsh tests\run.ps1` on Windows, CI's `check.yml` on Linux.

## The contract (MINOR 1, grown since)

Colon-called (a dot call errors): `lib:AddStore(tbl)`, `lib:Current()`, `lib:Last()`,
`lib:LearnedCount()`, `lib:Forget()`, `lib:Nodes()` (MINOR 3: `[id] = { id, name, zone,
continent, ns, faction }`, the library's own table, needing no store); EventRegistry `"LibTaxiTime.Changed"` `()`. Shapes and
meanings are in `LibTaxiTime.lua`'s header. Store keys the library owns: `routes`
(`[path] = { base, fast, baseAt, fastAt }`, a stamp per kind; a lone `at` from an early copy counts for both) and `current` (`{ route = { keys, names }, at, early }`). `AddStore` once the player is in the world (`IsPlayerInWorld()`, not `IsLoggedIn()`, which is true from `PLAYER_LOGIN` before the taxi state is ready: a host loaded on demand) resumes a flight in the air at once; before that, `PLAYER_ENTERING_WORLD` does.
**Within MAJOR 1 the API only grows**: never remove, rename or change the meaning of a function,
field, key, event or source name (`"learned"`, `"route"`, `"estimate"`; the factions
`"Alliance"`, `"Horde"`, `"Neutral"`). GlassPanel's own
`GlassPanel.Flight` (API 1) passes this shape through to GUF.

## Timing facts (measured in game 2026-10-22; written to the porting guide)

- **No client duration API.** Time = path length / `SPEED` (30 yd/s). Fitted: InFlight's
  measured Classic times (`..\References\Addons\MapMinimap\InFlightTaxiTimer`, MIT) against
  these lengths give 29.96 yd/s median over 266 direct routes, stdev 0.16; 2-hop routes 0.2 s
  median off; RestedXP's "Forever" table (CC BY-NC-SA: a check only, never shipped) is the same
  data. Multi-hop = the sum of hops.
- **Frequent Flier**: Legacy tree 1188, node 110300 (spell 1225490), 20% faster (InFlight,
  EllesmereUI). `ID ~= 110300` or a secret rank: unknown (an estimate, nothing learned).
- **Lifecycle** (EllesmereUI's on Forever; Codex-reviewed on GlassPanel #125): see the header.
  `UnitOnTaxi` may read false at `PLAYER_CONTROL_LOST`; a landing is control back plus off the
  taxi in either order within `SETTLE` of continuous time off the taxi.
- **Measured** (the owner's flights, `_classic_beta_` client, 2026-10-22): landed times within
  +0.4 s of length / 30 (Orgrimmar > Crossroads 110.4 s vs 110.1; back 141.9 vs 141.7; Crossroads >
  Ratchet 51.9 vs 51.5; Ratchet > Crossroads > Orgrimmar 209.8 vs 209.8, the sum of hops); node ids
  from `C_TaxiMap.GetAllTaxiNodes(GetTaxiMapID())` (23, 25, 80); Frequent Flier's node reads plainly
  (rank 0 there); a `/reload` mid-flight saves the flight to every store. Porting guide: "Flight-master
  flights".
- **Unmeasured:** Frequent Flier's 20%; `UnitOnTaxi` at `PLAYER_CONTROL_LOST`; which landing signal
  comes first (either order is handled).

## Which TaxiNodes rows are flight points (measured 2026-12-05, 1.60.1.71309)

AltStable's probe (AltStable#601; #8 here) read `C_TaxiMap.GetTaxiNodesForMap` on Kalimdor (1414)
and the Eastern Kingdoms (1415), away from a flight master: 74 nodes with their factions. The
client lists exactly the rows with `ContinentID` 0 or 1 and a faction bit in `Flags` (`& 1`
Alliance, `& 2` Horde, both neutral; the mounts `MountCreatureID_0` Horde / `_1` Alliance agree on
every row). It leaves out `Flags` 1024 rows (transports, quest paths, Programmer Isle, Northshire
Abbey), 3205 Tidegear Coast (1152), Alterac Valley's 59/60 and 3361. It still lists three old
Riverglades nodes, 3206-3208, named `zzOLD...`: the generator drops those too. That leaves 71, and
every one the probe saw matches its id, name, continent and faction (checked against the probe's log
when r3 was generated). `tests/test_nodes.lua` holds the per-continent and per-faction counts.

## On a new client build (new zones bring new flight paths)

Download `TaxiPath`, `TaxiPathNode` and `TaxiNodes` for the build
(`https://wago.tools/db2/<Table>/csv?build=<build>&product=wow_classic_beta`) into
`..\References\Forever\db\forever-taxi{path,pathnode,nodes}-<build>.csv`, run
`python Tools\taxi_routes.py` (newest build there), and diff `Routes.lua`. A changed `Routes.lua`
is a behaviour change: raise MINOR (in `LibTaxiTime.lua`, then regenerate so `Routes.lua`
follows). Until a path is baked in, a landing learns it.

## Upgrading in place (EMBEDDED-LIBRARIES section 5)

- State lives on `lib` and is reused in place (`lib.x = lib.x or {}`): `stores`, `state`
  (pending, flight, last, ticker, inWorld), `YARDS`, `NODES`, `errors`, `fileMinors`.
- **Installed once, dispatching at call time**: the `TakeTaxiNode` / `TaxiRequestEarlyLanding`
  hooks (`lib.hooked`), the one event frame (`lib.frame`), the ticker and timers all call through
  `lib.impl`. Never capture an impl function in a closure that outlives the load.
- Completion markers: `lib.fileMinors.LibTaxiTime` and `.Routes` on each file's last line;
  `AddStore` and `Nodes` error unless both equal the active MINOR.
- Each release is frozen as `tests/fixtures/{LibTaxiTime,Routes}-rN.lua` in the PR that raises MINOR
  to N (the test fails until it is; refreeze after any later change in that PR), and N is appended
  to `RELEASES` in `tests/test_upgrade.lua` (r1, r2, r3 so far). The test upgrades every
  older release in place with the current copy (r1's specifics: routes replaced, a dropped path gone,
  flight and stores kept), checks an older copy loading after it changes nothing, and **fails when the
  files differ from the release with the same MINOR: raise MINOR for any change**, a regenerated
  `Routes.lua` included. A synthetic copy at MINOR + 1 tests a newer copy over the current one
  (a dropped path and a dropped node gone, both tables kept).

## Toolchain

Lua 5.1 at `C:\Program Files (x86)\Lua\5.1\` (`lua.exe`, `luac.exe`). `pwsh tests\run.ps1`.
**Mutation-test a new test.** Shell edits on Windows: a heredoc may eat a backslash (a `\t` in a
path became a tab once); prefer the Edit tool for text with backslashes.

## Workflow

Issue → branch → PR → review (`/codex-consult`, launched by the owner) → the owner squash-merges.
Never commit to `main`. **Raise MINOR for every behaviour change, in the same PR**, and tag the
merge commit `rN` (`rN` == MINOR); never move or reuse a tag. Consumers bump their pin only in a
release they make anyway.

## Consulting Codex

The shared `codex-consult` skill (user level) has the invocation and the gotchas. For this repo:

For LibTaxiTime, good things to hand Codex:
- anything that changes the upgrade path: `lib.impl` dispatch, the hooks on `TakeTaxiNode` /
  `TaxiRequestEarlyLanding` (installed once), the one event frame, the ticker, the completion
  markers (a newer copy must take over a flight in the air; an older copy loading second must do
  nothing);
- anything that could break the additive-API contract (a removed or renamed function, field,
  store key, event or source name);
- the landing logic (control back and off the taxi in either order, `SETTLE`), what is learned
  and what isn't, and the stores (written to all, read newest);
- packaging: `.pkgmeta`, what a consumer's zip ends up holding under `Libs/LibTaxiTime-1.0/`.

**Always hand it `CLAUDE.md` alongside the diff or plan**, plus
`C:/Projects/WoW/References/Docs/PORTING-TBC-TO-FOREVER.md` and any `docs/` probe results. Those findings
were measured on the live client. Without them, a cold reviewer argues from Classic-era or Retail
behaviour that doesn't hold here: that auras throw for the whole group in combat, that secure
snippets and state drivers are broken, that some unit numbers are secret.
`C:/Projects/WoW/References/Forever/api/forever-api-<newest build>.md` is the full API surface when a question
turns on whether something exists. The precedent embedded library is `C:/Projects/WoW/LibGlass`, and the pilot consumer is
`C:/Projects/WoW/GlassPanel` (its `Plugins/Flight`); Glass Unit Frames is the second.
