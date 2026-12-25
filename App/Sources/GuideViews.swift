import SwiftUI
import UIKit

/// 1.35: How it works as pictures and short lines (his rule, 27 Nov 2026). Each part has a title,
/// one picture of the real screen with invented values (day and night, from picture mode, in
/// Assets.xcassets as Guide-<name>-day|night) and a few lines of one sentence each. A busy picture
/// carries numbered circles; the line with the same number explains that spot. A tap on the
/// picture opens it bigger, with its lines and a pinch to zoom.

/// A numbered circle on a picture, in points of that picture (402 x 874, the iPhone's screen).
struct GuideMark: Identifiable {
    let n: Int
    let x: CGFloat
    let y: CGFloat
    var id: Int { n }
    init(_ n: Int, _ x: CGFloat, _ y: CGFloat) { self.n = n; self.x = x; self.y = y }
}

/// One line of a part: with a number (it explains that circle) or without one.
struct GuideLine: Identifiable {
    let id = UUID()
    let n: Int?
    let text: String
    static func n(_ n: Int, _ text: String) -> GuideLine { GuideLine(n: n, text: text) }
    static func plain(_ text: String) -> GuideLine { GuideLine(n: nil, text: text) }
}

struct GuidePart: Identifiable {
    let title: String
    var picture: String? = nil
    var marks: [GuideMark] = []
    let lines: [GuideLine]
    var id: String { title }
}

private let guidePictureSize = CGSize(width: 402, height: 874)

/// The numbered circle: dark with a white ring by day, white with a dark ring by night.
struct GuideNumber: View {
    let n: Int
    var size: CGFloat = 20
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        Text(String(n))
            .font(.system(size: size * 0.6, weight: .bold, design: .rounded))
            .foregroundStyle(dark ? Color.black : Color.white)
            .frame(width: size, height: size)
            .background(Circle().fill(dark ? Color.white : Color(white: 0.12)))
            .overlay(Circle().stroke(dark ? Color.black.opacity(0.6) : Color.white, lineWidth: 1.5))
            .accessibilityHidden(true)
    }
}

/// A picture (day or night as the phone is) with its numbered circles.
struct GuidePicture: View {
    let name: String
    let marks: [GuideMark]
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        Image("Guide-\(name)-\(scheme == .dark ? "night" : "day")")
            .resizable().interpolation(.high)
            .aspectRatio(guidePictureSize, contentMode: .fit)
            .clipShape(shape)
            .overlay(shape.stroke(Color.gray.opacity(0.35), lineWidth: 1))
            .overlay {
                GeometryReader { geo in
                    let scale = geo.size.width / guidePictureSize.width
                    ForEach(marks) { mark in
                        GuideNumber(n: mark.n, size: 20 * min(max(scale, 0.85), 1.4))
                            .position(x: mark.x * scale, y: mark.y * scale)
                    }
                }
            }
    }
}

/// The short lines of a part: a numbered circle before a line that explains one, a dash before the others.
struct GuideLines: View {
    let lines: [GuideLine]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(lines) { line in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if let n = line.n {
                        GuideNumber(n: n, size: 18)
                    } else {
                        Text("\u{2013}").foregroundStyle(.secondary).frame(width: 18)
                    }
                    Text(line.text).fixedSize(horizontal: false, vertical: true)
                }
                .font(.callout)
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A part on its own: the picture as wide as the screen allows, pinch or double-tap to go closer, its lines under it.
struct GuideViewerView: View {
    let part: GuidePart
    @Environment(\.dismiss) private var dismiss
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let name = part.picture {
                        ScrollView([.horizontal, .vertical]) {
                            GuidePicture(name: name, marks: part.marks)
                                .frame(width: 358 * min(max(zoom * pinch, 1), 3))
                        }
                        .scrollBounceBehavior(.basedOnSize)
                        .frame(maxWidth: .infinity)
                        .gesture(MagnificationGesture()
                            .updating($pinch) { value, state, _ in state = value }
                            .onEnded { zoom = min(max(zoom * $0, 1), 3) })
                        .onTapGesture(count: 2) { withAnimation { zoom = zoom > 1 ? 1 : 2 } }
                    }
                    GuideLines(lines: part.lines)
                }
                .padding(16)
                .accessibilityIdentifier("guideViewer")
            }
            .navigationTitle(part.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("guideViewer-done")
                }
            }
        }
    }
}

/// How it works (Settings › How it works): parts with their pictures and lines.
struct GuidePage: View {
    @State private var opened: GuidePart?

    var body: some View {
        List {
            Group {
            // 1.52: the very first line opens this app's course in the browser.
            if let course = URL(string: "https://claude.ai/artifact/8U8HWHvUNAma25738Utyma") {
                Link(destination: course) {
                    Text("Course: learn it with a practice screen")
                        .font(.headline).foregroundStyle(Color.accentColor)
                }
                .accessibilityIdentifier("guide-course")
            }
            ForEach(Guide.parts) { part in
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        if let name = part.picture {
                            Button { opened = part } label: {
                                GuidePicture(name: name, marks: part.marks)
                                    .frame(maxWidth: 300)
                            }
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel("Picture of \(part.title). Tap to see it bigger")
                            .accessibilityIdentifier("guidePicture-\(name)")
                            // The screen itself says what a tap does.
                            Text("Tap the picture to see it bigger")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .accessibilityHidden(true)
                        }
                        GuideLines(lines: part.lines)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text(part.title)
                }
            }
            }
            .tightRows()
        }
        .tightList()
        .navigationTitle("How it works")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $opened) { GuideViewerView(part: $0) }
    }
}
