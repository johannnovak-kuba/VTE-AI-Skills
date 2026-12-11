# WSSales dump analysis and concurrency pitfalls

Applies when the IIS worker (`w3wp`) or IIS Express hangs, spins the CPU or crashes. Source: JNO's `Analyse de dump w3wp et pieges de concurrence.md`, translated.

## Taking a dump

- Find the PID: Task Manager, *Details* tab, with the *PID* and *Command line* columns, or `appcmd list wp`.
- Full dump: `procdump -accepteula -ma <PID>`. CPU spin: `procdump -accepteula -ma -c 80 -s 60 -n 3 <PID>` (3 dumps when the CPU stays above 80 % for 60 s).
- Never stop or dump a production process without the user's approval.

## Analysing a 32-bit dump

- Use the **x86** debugger for a 32-bit process: `${env:ProgramFiles(x86)}\Windows Kits\10\Debuggers\x86\cdb.exe`, with `-z <dump> -cf <command file>`. Give the command file a new name for each run.
- Commands: `.symfix`, `.reload`, `!runaway 7` (CPU time per thread), `~*kb`, `.loadby sos clr`, then `~<n>s` and `!clrstack` for a thread, and `!threads`.
- Extract compressed dumps with `7z x`.

### Signature of a corrupted Dictionary

Several threads with minutes of CPU time each, all inside `Dictionary<,>.Insert`, `FindEntry` or `TryGetValue`: an endless loop in a corrupted collision chain. The process runs at about 100 % CPU, then freezes. On .NET Framework the corruption shows as this loop; on .NET Core as an exception about a concurrent update.

## Concurrency pitfalls

- A `static Dictionary` or `static List` in the data or business layer, read and written by concurrent requests without synchronisation (e.g. caches in repositories and setting managers, static observer lists). Use `ConcurrentDictionary.GetOrAdd`, or a lock plus a snapshot for lists.
- `SaleEngine` is transient (Unity): an object created per instance that registers itself in a static list (an observer) leaks one entry per request. It must unregister (`IDisposable`).
- A background task without `try` / `catch` kills the IIS process on an unhandled exception.
- Confirm each suspected cause with a standalone repro (a barrier plus N threads, compiled with the Visual Studio `csc`) before fixing it.
