import SwiftUI

struct TimerTheme: Identifiable {
    let id: String
    let name: String
    let colorScheme: ColorScheme
    let preview: AnyView
    let screen: (TimerSnapshot) -> AnyView
}

@MainActor
enum TimerThemes {
    static let all: [TimerTheme] = [
        TimerTheme(
            id: "boring",
            name: "Boring",
            colorScheme: .light,
            preview: AnyView(BoringThemePreview()),
            screen: { AnyView(BoringTimerView(snapshot: $0)) },
        ),
        TimerTheme(
            id: "mr-smiles",
            name: "Mr Smiles",
            colorScheme: .dark,
            preview: AnyView(MrSmilesThemePreview()),
            screen: { AnyView(MrSmilesTimerView(snapshot: $0)) },
        ),
        TimerTheme(
            id: "he-loves-me",
            name: "He Loves Me",
            colorScheme: .light,
            preview: AnyView(HeLovesMeThemePreview()),
            screen: { AnyView(HeLovesMeTimerView(snapshot: $0)) },
        ),
        TimerTheme(
            id: "paper-crane",
            name: "千羽鶴",
            colorScheme: .light,
            preview: AnyView(PaperCraneThemePreview()),
            screen: { AnyView(PaperCraneTimerView(snapshot: $0)) },
        ),
        TimerTheme(
            id: "graveyard",
            name: "Graveyard",
            colorScheme: .dark,
            preview: AnyView(GraveyardThemePreview()),
            screen: { AnyView(GraveyardTimerView(snapshot: $0)) },
        ),
        TimerTheme(
            id: "plane",
            name: "Bon Voyage",
            colorScheme: .light,
            preview: AnyView(PlaneThemePreview()),
            screen: { AnyView(PlaneTimerView(snapshot: $0)) },
        ),
        TimerTheme(
            id: "christmas",
            name: "Christmas",
            colorScheme: .dark,
            preview: AnyView(ChristmasTreeThemePreview()),
            screen: { AnyView(ChristmasTreeTimerView(snapshot: $0)) },
        ),
    ]

    static func resolve(_ id: String) -> TimerTheme {
        all.first { $0.id == id } ?? all[0]
    }
}
