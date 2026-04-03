//
//  MeetlyAPPApp.swift
//  MeetlyAPP
//
//  Created by Muhammad Umair on 03/04/2026.
//

import SwiftUI

@main
struct MeetlyAPPApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var container = AppDIContainer()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(container)
        }
    }
}
