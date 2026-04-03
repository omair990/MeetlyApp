//
//  ContentView.swift
//  MeetlyAPP
//
//  Created by Muhammad Umair on 03/04/2026.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var container: AppDIContainer

    var body: some View {
        HomeView(container: container)
    }
}

#Preview {
    ContentView()
        .environmentObject(AppDIContainer())
}
