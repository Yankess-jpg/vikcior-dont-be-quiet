# Vikcior Don't Be Quiet

Eksport place'a z Roblox Studio wygenerowany przez serwer MCP `Roblox_Studio`.

- **Place ID:** `109603827309877`
- **Game (Universe) ID:** `10790025992`
- **Skrypty:** 32 (wszystkie zweryfikowane co do bajtu względem `Source` w Studio)
- **Instancje w DataModel:** 11 014 (w tym 10 915 w `Workspace`)

## Struktura repozytorium

```text
.
├── VciorBequeit - wstepny plik.rbxl # Pełna kopia projektu Roblox Studio (1:1, otwieralna w Studio)
├── default.project.json             # Konfiguracja projektu Rojo
├── scripts-manifest.json            # Manifest wszystkich 32 skryptów (klasa, ścieżka, bajty, RunContext)
├── src/                             # Wszystkie skrypty Luau (struktura zgodna z Rojo)
│   ├── ReplicatedStorage/           # 3 ModuleScripts (GameAudio, SchoolTheme, UIHelpers)
│   ├── ServerScriptService/         # 10 Server Scripts
│   ├── ServerStorage/.build/        # 2 skrypty notatek/zadań (.build)
│   ├── StarterPlayer/
│   │   └── StarterPlayerScripts/    # 15 LocalScripts
│   └── Workspace/DrzwiMasywne/      # DoorServerController (Server) + DoorSmoothClientAnimator (Client)
└── place/                           # Zrzut hierarchii i metadanych (JSON)
    ├── services.json                         # Wszystkie usługi poza Workspace (Lighting, ReplicatedStorage, StarterPack, TextChatService, itd.)
    ├── workspace-outside-classroom.json      # Wszystkie obiekty w Workspace poza Classroom (np. NauczycielR6, DrzwiMasywne, ClassroomExterior...)
    ├── workspace-classroom-props.json        # Walls, podłoga, InteractiveProps, SalaDetails
    ├── workspace-classroom-windows-ceiling.json # okna, Celing
    └── workspace-classroom-desks.json        # Pozycje/pivoty/atrybuty/elementy interaktywne wszystkich 19 biurek + szablony BiurkoSzkolne_1 i BiurkoNauczyciela
```

## Pełna kopia binarna (`.rbxl`)

Repozytorium zawiera pełny plik projektu **`VciorBequeit - wstepny plik.rbxl`** (434 266 B), zapisany bezpośrednio z Roblox Studio — można go otworzyć dwuklikiem w Studio jako kompletną kopię 1:1 (razem z `Workspace`, wszystkimi biurkami, `CFrame`, siatkami, unionami, UI i skryptami).

Folder `src/` oraz `place/` służą dodatkowo do wygodnego przeglądania kodu, historii zmian (diffów) i pracy z Rojo bezpośrednio na GitHubie.
