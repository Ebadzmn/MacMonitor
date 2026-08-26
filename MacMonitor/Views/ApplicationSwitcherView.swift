//
//  ApplicationSwitcherView.swift
//  MacMonitor
//

import SwiftUI

public struct ApplicationSwitcherView: View {
    @ObservedObject var manager: AppSwitcherManager

    public var body: some View {
        SwitcherView(manager: manager)
    }
}
