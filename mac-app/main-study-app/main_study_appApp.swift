//
//  main_study_appApp.swift
//  main-study-app
//
//  Created by Khresna Sariyanto on 10/06/26.
//

import SwiftUI

@main
struct main_study_appApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
                .tint(.brand)
        }
        // Hides the "main-study-app" title bar chrome.
        // The window controls (●●●) float over the content; our brand header
        // fills from the very top of the window.
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 780, height: 560)
    }
}
