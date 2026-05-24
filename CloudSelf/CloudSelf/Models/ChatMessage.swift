import Foundation

enum MessageSender {
    case ai
    case user
}

struct ChatMessage: Identifiable {
    let id = UUID()
    let sender: MessageSender
    let content: String
    let timestamp: Date
    let actions: [MessageAction]?
}

struct MessageAction: Identifiable {
    let id = UUID()
    let title: String
    let style: ActionStyle
}

enum ActionStyle {
    case primary
    case secondary
    case outline
}
