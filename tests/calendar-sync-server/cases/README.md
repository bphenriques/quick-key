# Cases

Each folder is one case of calendar-sync against a radicale on loopback, run by `../run.sh` on a calendar of its own:

```
<case>/
  case.json             what quick-key and the server do, and what must follow
  input/<href>          the tasks on the server before the first run
```

- A file name is the path segment as it goes on the wire (`x@y.ics`, `caf%C3%A9.ics`); a task is named by it without `.ics`, an add by its title.
- `@TODAY@` in an input or in case.json is today's UTC date, `20261222`, for a task done recently enough to show.
- A run is `before`, then `emptyHere`, then `ops`, then one sync, then `expect` and `changes`.

## case.json

- `name`: what the case shows.
- `bug`: `{doc, fails}`, a known bug. The case passes while it fails with a message holding `fails`, and fails once it
  passes: then drop `bug`.
- `auth`: `password` gives it in calendars.yaml; else a `passwordFile`.
- `runs`, in order:
  - `password`: this run's password file, instead of the right one.
  - `before`: another client on the server, `{edit, set}` setting properties on a task (null drops one), or `{remove}`.
  - `emptyHere`: true deletes every task of quick-key's copy, as by hand.
  - `ops`: quick-key's `{done}`, `{reopen}` by title, or `{add, due, priority}`; `refused` is the reason it must fail with.
  - `changes`: task, or `*`, to the properties this run may change on the server; every other line stays, in any order.
  - `expect`:
    - `status`: the sync's exit (default 0); `error`: a regex both files' `error` matches (default none);
    - `tasks`: title to fields some task of that title in tasks.json has, or null when none;
    - `server`: task, or a UID prefix ending in `*`, to properties of its stored file (a regex the value matches whole, true present, null absent; `href` the path it is stored at), or null when gone;
    - `count`: the tasks the calendar holds.
