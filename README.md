# Vikcior Don't Be Quiet

Eksport place'a z Roblox Studio wygenerowany przez serwer MCP `Roblox_Studio`.

- **Place ID:** `109603827309877`
- **Game (Universe) ID:** `10790025992`
- **Skrypty:** 32 (wszystkie zweryfikowane co do bajtu względem `Source` w Studio)
- **Instancje w DataModel:** 11 014 (w tym 10 915 w `Workspace`)

## Struktura repozytorium

```text
.
├── default.project.json          # Konfiguracja projektu Rojo
├── scripts-manifest.json         # Manifest wszystkich 32 skryptów (klasa, ścieżka, bajty, RunContext)
├── src/                          # Wszystkie skrypty Luau (struktura zgodna z Rojo)
│   ├── ReplicatedStorage/        # 3 ModuleScripts (GameAudio, SchoolTheme, UIHelpers)
│   ├── ServerScriptService/      # 10 Server Scripts
│   ├── ServerStorage/.build/     # 2 skrypty notatek/zadań (.build)
│   ├── StarterPlayer/
│   │   └── StarterPlayerScripts/ # 15 LocalScripts
│   └── Workspace/DrzwiMasywne/   # DoorServerController (Server) + DoorSmoothClientAnimator (Client)
└── place/                        # Pełny zrzut hierarchii i metadanych (JSON)
    ├── services.json                         # Wszystkie usługi poza Workspace (Lighting, ReplicatedStorage, StarterPack, TextChatService, itd.)
    ├── workspace-outside-classroom.json      # Wszystkie obiekty w Workspace poza Classroom (np. NauczycielR6, DrzwiMasywne, ClassroomExterior...)
    ├── workspace-classroom-props.json        # Walls, podłoga, InteractiveProps, SalaDetails
    ├── workspace-classroom-windows-ceiling.json # okna, Celing
    └── workspace-classroom-desks.json        # Pozycje/pivoty/atrybuty/elementy interaktywne wszystkich 19 biurek + szablony BiurkoSzkolne_1 i BiurkoNauczyciela
```

## Uwaga dotycząca pełnej kopii binarnej (`.rbxl` / `.rbxlx`)

Eksport przez MCP zapisuje kompletny kod źródłowy skryptów, hierarchię, właściwości, atrybuty, tagi, `ProximityPrompt`, światła, dźwięki oraz układ modeli. Nie zawiera jednak binarnych geometrii `CSG`/`UnionOperation`, `Terrain` ani surowych siatek `MeshPart`.

Aby mieć również 100% binarną kopię zapasową place'a w tym repozytorium, w Roblox Studio wybierz **Plik → Zapisz do pliku** (`.rbxl` lub `.rbxlx`) i wrzuć zapisany plik do tego folderu, a następnie zrób `git add` + `git commit` + `git push`.
