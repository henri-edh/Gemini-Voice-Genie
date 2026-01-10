import SwiftUI

struct ChatQuickActions: View {
    let actions: [QuickAction]
    let onActionTap: (QuickAction) -> Void
    
    var body: some View {
        if !actions.isEmpty {
            HStack(spacing: 10) {
                ForEach(actions.prefix(3)) { action in
                    Button(action: { onActionTap(action) }) {
                        Text(action.title)
                            .font(ChatDesignTokens.Typography.actionFont)
                            .foregroundColor(ChatDesignTokens.Colors.quickActionText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: ChatDesignTokens.CornerRadius.actionButton)
                                    .fill(ChatDesignTokens.Colors.quickActionBackground)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: ChatDesignTokens.CornerRadius.actionButton)
                                    .stroke(ChatDesignTokens.Colors.quickActionBorder, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, ChatDesignTokens.Spacing.horizontal)
            .padding(.vertical, ChatDesignTokens.Spacing.medium)
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        ChatQuickActions(
            actions: [
                QuickAction(title: "Check Status", isPrimary: false) {},
                QuickAction(title: "Cancel Order", isPrimary: false) {},
                QuickAction(title: "Speak to Agent", isPrimary: false) {}
            ],
            onActionTap: { _ in }
        )
    }
    .padding(.vertical)
    .background(ChatDesignTokens.Colors.background)
}
