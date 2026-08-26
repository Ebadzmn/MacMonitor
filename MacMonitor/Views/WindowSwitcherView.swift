//
//  WindowSwitcherView.swift
//  MacMonitor
//

import SwiftUI

public struct WindowSwitcherView: View {
    @ObservedObject var manager: AppSwitcherManager

    public var body: some View {
        SwitcherView(manager: manager)
    }
}
