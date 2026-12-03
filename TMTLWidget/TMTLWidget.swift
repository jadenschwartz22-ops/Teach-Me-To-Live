import SwiftUI
import WidgetKit

/// One tap to the composer with the keyboard up. Nothing to refresh.
@main
struct WriteWisdomWidget: Widget {
    private var families: [WidgetFamily] {
#if targetEnvironment(macCatalyst)
        [.systemSmall]
#else
        [.systemSmall, .accessoryCircular]
#endif
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WriteWisdom", provider: Provider()) { _ in WriteWisdomView() }
            .configurationDisplayName("Write Wisdom")
            .description("Tap and start typing.")
            .supportedFamilies(families)
    }
}

private struct Entry: TimelineEntry { let date = Date() }

private struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry() }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(Entry()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [Entry()], policy: .never))
    }
}

private struct WriteWisdomView: View {
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if family == .systemSmall {
                VStack(alignment: .leading) {
                    Image(systemName: "square.and.pencil").font(.title).foregroundStyle(.yellow)
                    Spacer()
                    Text("Write\nwisdom").font(.custom("Palatino", size: 22)).foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ZStack {
                    AccessoryWidgetBackground()
                    Image(systemName: "square.and.pencil").font(.title2)
                }
            }
        }
        .widgetURL(URL(string: "tmtl2://compose"))
        .containerBackground(.black, for: .widget)
    }
}
