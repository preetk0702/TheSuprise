//
//  TheSurpriseApp.swift
//  TheSurprise
//
//  Created by Preet Patel on 6/23/25.
//

import SwiftUI

@main
struct TheSurpriseApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var lockTrigger = 0
    var body: some Scene {
        WindowGroup {
            ContentView(lockTrigger: $lockTrigger)
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .background || newPhase == .inactive {
                lockTrigger += 1
            }
        }
    }
}
