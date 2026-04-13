//
//  View+Modifiers.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import SwiftUI

struct LiquidCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(baseFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .strokeBorder(borderGradient, lineWidth: 1)
                    )
            )
            .shadow(
                color: .black.opacity(colorScheme == .dark ? 0.18 : 0.06),
                radius: 14,
                x: 0,
                y: 8
            )
    }

    private var baseFill: LinearGradient {
        LinearGradient(
            colors: colorScheme == .dark
                ? [Color.white.opacity(0.11), Color.white.opacity(0.05)]
                : [Color.white.opacity(0.92), Color.white.opacity(0.78)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var borderGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(colorScheme == .dark ? 0.16 : 0.68),
                Color.white.opacity(colorScheme == .dark ? 0.05 : 0.20)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct PressableScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.20, dampingFraction: 0.82), value: configuration.isPressed)
    }
}

struct HoverLiftModifier: ViewModifier {
    @State private var isHovering = false

    func body(content: Content) -> some View {
        #if os(iOS)
        content
        #else
        content
            .scaleEffect(isHovering ? 1.012 : 1)
            .offset(y: isHovering ? -2 : 0)
            .shadow(color: .black.opacity(isHovering ? 0.12 : 0), radius: 10, x: 0, y: 4)
            .animation(.spring(response: 0.20, dampingFraction: 0.82), value: isHovering)
            .onHover { isHovering = $0 }
        #endif
    }
}

extension View {
    func liquidCardStyle() -> some View { modifier(LiquidCardModifier()) }
    func hoverLift() -> some View { modifier(HoverLiftModifier()) }
}
