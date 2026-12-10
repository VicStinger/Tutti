import SwiftUI
import WidgetKit

@main
struct TuttiWidgetBundle: WidgetBundle {
    var body: some Widget {
        TuneUpWidget()
        TempoWidget()
    }
}

extension WidgetPane {
    /// The slot a widget family gives the shared views.
    init(_ family: WidgetFamily) {
        switch family {
        case .systemSmall: self = .small
        case .systemMedium: self = .medium
        case .accessoryCircular: self = .circular
        case .accessoryRectangular: self = .rectangular
        case .accessoryInline: self = .inline
        default: self = .small
        }
    }
}
