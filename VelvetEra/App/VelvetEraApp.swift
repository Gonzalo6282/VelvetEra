import SliceUI
import SwiftData
import SwiftUI

@main
struct VelvetEraApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    let container: ModelContainer

    init() {
        Pro.configure()
        Reminders.showWhileOpen()
        // On-device store for v1. iCloud sync (CloudKit) comes with SliceStorage.
        let schema = Schema(Store.models)
        let config = ModelConfiguration("VelvetEra", schema: schema, cloudKitDatabase: .none)
        do {
            container = try ModelContainer(for: schema, configurations: config)
        } catch {
            // A broken store must not stop the app opening: start a fresh one in memory.
            container = try! ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        }
        SliceTheme.appDefault = .velvet
        #if VETEST
        VelvetDemo.run(context: container.mainContext)
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .sliceTheme(.velvet)
                .preferredColorScheme(.light)
                .tint(VelvetColor.accent)
        }
        .modelContainer(container)
    }
}
