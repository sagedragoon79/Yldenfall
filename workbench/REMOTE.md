# The remote workbench

A private claude.ai artifact, **Yldenfall workbench**, that Sean opens away from the PC (his ask, 2026-12-22):
https://claude.ai/artifact/UAGwTYCx28FZrZvbV463GX (slug `dbf242ad-852b-46ec-bdfb-d109d0c4c044`).
It is the same `index.html` as the local workbench, with a copy of its data, pictures and clips. An artifact can't
reach the PC, so it is as fresh as the last sync. Sean's notes wait in its database until a sync brings them in.

Only Claude can sync it, with the `claude-artifacts` tools (load them with ToolSearch):
`db_list`, `get_artifact`, `publish_files`.

## Sync in: at the start of a pass, before reading notes.json

1. `db_list` with the slug, collection `notes`, `as_file: true`, `limit: 1000`.
2. `python workbench/remote.py notes <the saved file>`. It adds each new note to `notes.json` once, as status `new`.

They are Sean's notes: only the artifact's owner can write there. With nothing to list, go on.

## Sync out: once "doing" is set, and again as the last step of the pass

1. `python workbench/remote.py stage` builds `workbench/.remote/site` and writes `workbench/.remote/changes.json`.
2. `get_artifact` for the live `version`, and check that `read` is still `owner`. If it isn't, stop: Sean shared it, so ask
   him under "stuck" before sending more.
3. For each list in `publishes`, in order: `publish_files` with the slug, `base_version` (from step 2, then from each result)
   and the list as `files`. Send `remove` with the last one. Leave out title, icon and mode.
4. `python workbench/remote.py published`, only after every publish went through.

Look at new pictures before they go up, as for the local workbench. A run that stands down but writes to "stuck" syncs out
too, so Sean sees why. If a sync fails, or the tools are missing, say so in the run's report and carry on with the pass.

## Rules

- Never share it, loosen its database rules, or publish it to a new artifact. It holds unreleased art.
- What goes up: the catalogue's pictures, the pictures and clips at the top of `shots/`, and `clips/`. Never third-party
  packs, `docs/reference/`, keys or passwords. Keep reference art out of the top of `shots/`.
- Sync at the start and the end of a pass only, never on a timer. The Vercel copy was retired for syncing every minute.
- `workbench/.remote/` is ignored by git. If `published.json` is lost, the next sync sends every file again, which is safe.
- Clips go up as MP4, which needs `pip install imageio-ffmpeg`. Without it they go up as GIFs, about ten times larger.
