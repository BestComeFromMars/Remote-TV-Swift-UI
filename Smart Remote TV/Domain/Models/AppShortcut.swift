//
//  AppShortcut.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import Foundation

struct AppShortcut: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let icon: String
}
