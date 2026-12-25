import ExpenseCore
import PhotosUI
import SwiftUI
import UIKit

/// 1.13: one photo per expense — taken with the camera or chosen from the photo library,
/// kept as a JPEG (longest side 1600 px) with a small copy (120 px) for the list rows.
enum Photos {
    static func jpeg(_ image: UIImage, longest: CGFloat, quality: CGFloat) -> Data? {
        let size = image.size
        let scale = min(1, longest / max(size.width, size.height, 1))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: quality)
    }

    /// Review 1.56: from the photo library's data, away from the screen's work.
    nonisolated static func both(data: Data) -> (photo: Data, thumb: Data?)? {
        guard let image = UIImage(data: data) else { return nil }
        let made = both(image)
        guard let photo = made.photo else { return nil }
        return (photo, made.thumb)
    }

    /// The photo and its small copy.
    static func both(_ image: UIImage) -> (photo: Data?, thumb: Data?) {
        (jpeg(image, longest: 1600, quality: 0.7), jpeg(image, longest: 120, quality: 0.7))
    }

    /// UI tests cannot use the camera or the library: a made-up picture instead.
    static var testImage: UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 400, height: 300)).image { ctx in
            UIColor.systemTeal.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 400, height: 300))
        }
    }
}

/// The Photo section of the check sheet.
struct PhotoSection: View {
    @Binding var photo: Data?
    @Binding var thumb: Data?
    /// 1.35: the identifier start — "entry-photo" on the check sheet, "place-photo" on a place.
    var id = "entry-photo"
    /// 1.41: on the check sheet a photo can be read as a receipt; `note` says what came of it.
    var onRead: (() -> Void)? = nil
    var reading = false
    var note: String? = nil
    @State private var libraryItem: PhotosPickerItem?
    @State private var showLibrary = false
    @State private var showCamera = false
    @State private var showBig = false

    private var hasCamera: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    var body: some View {
        Section {
            if let photo, let image = UIImage(data: photo) {
                Button { showBig = true } label: {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 160)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .listRowInsets(EdgeInsets(top: 6, leading: 14, bottom: 6, trailing: 14))
                .accessibilityLabel("Photo")
                .accessibilityIdentifier(id)
                .sheet(isPresented: $showBig) {
                    PhotoViewer(image: image)
                }
                if let onRead {
                    Button { onRead() } label: {
                        Label(reading ? "Reading…" : "Read the receipt", systemImage: "text.viewfinder")
                            .fontWeight(.semibold)
                    }
                    .disabled(reading)
                    .accessibilityIdentifier("entry-receipt-read")
                    if let note {
                        Text(note)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("entry-receipt-note")
                    }
                }
                Button("Remove photo", role: .destructive) {
                    self.photo = nil
                    thumb = nil
                }
                .accessibilityIdentifier(id + "-remove")
            } else {
                // 1.14 (his ask): small buttons with hand-drawn icons (AMS Icon Library style).
                // 1.20 (his mark check, 19 Nov): each with its word — a symbol alone is not enough.
                HStack(spacing: 8) {
                    Text("Photo").foregroundStyle(.secondary)
                    Spacer()
                    if hasCamera {
                        Button { showCamera = true } label: {
                            HStack(spacing: 5) {
                                LineIcon(shape: CameraGlyph(), size: 18)
                                Text("Take photo").font(.subheadline.weight(.semibold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .frame(height: 32)
                            .background(Capsule().fill(Color.accentColor))
                        }
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier(id + "-camera")
                    }
                    Button {
                        if ExpensesApp.uiTesting { set(Photos.testImage) } else { showLibrary = true }
                    } label: {
                        HStack(spacing: 5) {
                            LineIcon(shape: PictureGlyph(), size: 18)
                            Text("Choose photo").font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(Color.accentColor)
                        .padding(.horizontal, 10)
                        .frame(height: 32)
                        .background(Capsule().fill(Color.accentColor.opacity(0.15)))
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier(id + "-choose")
                }
                .listRowInsets(EdgeInsets(top: 6, leading: 14, bottom: 6, trailing: 14))
                .photosPicker(isPresented: $showLibrary, selection: $libraryItem, matching: .images)
                .onChange(of: libraryItem) { _, item in
                    guard let item else { return }
                    Task {
                        if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                            set(image)
                        }
                        libraryItem = nil
                    }
                }
                .fullScreenCover(isPresented: $showCamera) {
                    CameraPicker { image in
                        set(image)
                        // 1.15 (his ask): a photo taken in the app also goes to Apple Photos.
                        // The iPhone asks once; a no keeps the photo with the expense only.
                        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                    }
                        .ignoresSafeArea()
                }
            }
        }
    }

    private func set(_ image: UIImage) {
        let made = Photos.both(image)
        photo = made.photo
        thumb = made.thumb
    }
}

/// The photo big, with Done.
struct PhotoViewer: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss
    /// 1.19 (his pick): pinch to zoom (1× to 5×), drag to move, double-tap for 2.5× and back.
    @State private var zoom: CGFloat = 1
    @State private var zoomStart: CGFloat = 1
    @State private var shift: CGSize = .zero
    @State private var shiftStart: CGSize = .zero

    var body: some View {
        NavigationStack {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .scaleEffect(zoom)
                .offset(shift)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .clipped()
                .gesture(
                    MagnifyGesture()
                        .onChanged { zoom = min(5, max(1, zoomStart * $0.magnification)) }
                        .onEnded { _ in
                            zoomStart = zoom
                            if zoom == 1 { withAnimation { shift = .zero }; shiftStart = .zero }
                        }
                        .simultaneously(with: DragGesture()
                            .onChanged { v in
                                guard zoom > 1 else { return }
                                shift = CGSize(width: shiftStart.width + v.translation.width,
                                               height: shiftStart.height + v.translation.height)
                            }
                            .onEnded { _ in shiftStart = shift })
                )
                .onTapGesture(count: 2) {
                    withAnimation {
                        zoom = zoom > 1 ? 1 : 2.5
                        shift = .zero
                    }
                    zoomStart = zoom
                    shiftStart = .zero
                }
                .accessibilityValue("zoom \(Int((zoom * 100).rounded()))")
                .accessibilityLabel("Photo")
                .accessibilityIdentifier("photo-viewer-image")
                .navigationTitle("Photo")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                            .accessibilityIdentifier("photo-viewer-done")
                    }
                }
        }
    }
}

/// The iPhone's camera, for one photo.
struct CameraPicker: UIViewControllerRepresentable {
    let onPick: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onPick(image) }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}

/// A hand-drawn line icon on the AMS Icon Library's grid: 24 × 24, one 1.9 stroke, round ends, no fill.
struct LineIcon<S: Shape>: View {
    let shape: S
    var size: CGFloat = 24

    var body: some View {
        shape
            .stroke(style: StrokeStyle(lineWidth: 1.9 * size / 24, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
    }
}

/// Draws on a 24-point grid, scaled to the frame it is given.
private func grid(_ rect: CGRect, _ build: (inout Path) -> Void) -> Path {
    var p = Path()
    build(&p)
    let k = min(rect.width, rect.height) / 24
    return p.applying(CGAffineTransform(scaleX: k, y: k).concatenating(
        CGAffineTransform(translationX: rect.minX, y: rect.minY)))
}

/// The library's "camera" (AMS Packing TemplateIcons).
struct CameraGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        grid(rect) { p in
            p.move(to: CGPoint(x: 3.5, y: 8))
            p.addLine(to: CGPoint(x: 7.5, y: 8))
            p.addLine(to: CGPoint(x: 9, y: 5.5))
            p.addLine(to: CGPoint(x: 15, y: 5.5))
            p.addLine(to: CGPoint(x: 16.5, y: 8))
            p.addLine(to: CGPoint(x: 20.5, y: 8))
            p.addLine(to: CGPoint(x: 20.5, y: 19))
            p.addLine(to: CGPoint(x: 3.5, y: 19))
            p.closeSubpath()
            p.addEllipse(in: CGRect(x: 8.6, y: 9.9, width: 6.8, height: 6.8))
        }
    }
}

/// New in 1.14, drawn in the library's style: a picture — frame, two hills, a sun.
struct PictureGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        grid(rect) { p in
            p.addRoundedRect(in: CGRect(x: 3.5, y: 5, width: 17, height: 14), cornerSize: CGSize(width: 2, height: 2))
            p.move(to: CGPoint(x: 3.5, y: 16.5))
            p.addLine(to: CGPoint(x: 9, y: 11))
            p.addLine(to: CGPoint(x: 13.5, y: 15.5))
            p.addLine(to: CGPoint(x: 16, y: 13))
            p.addLine(to: CGPoint(x: 20.5, y: 17.5))
            p.addEllipse(in: CGRect(x: 14, y: 7.5, width: 3.2, height: 3.2))
        }
    }
}

// 1.60 (his ask): the check sheet's buttons without words, drawn on the same 24-point grid.

private func man(_ p: inout Path, x: CGFloat) {
    p.addEllipse(in: CGRect(x: x - 2.3, y: 2.2, width: 4.6, height: 4.6))
    // Square shoulders and two straight legs.
    p.move(to: CGPoint(x: x - 4, y: 14.5))
    p.addLine(to: CGPoint(x: x - 4, y: 11.2))
    p.addQuadCurve(to: CGPoint(x: x - 2, y: 9.4), control: CGPoint(x: x - 4, y: 9.4))
    p.addLine(to: CGPoint(x: x + 2, y: 9.4))
    p.addQuadCurve(to: CGPoint(x: x + 4, y: 11.2), control: CGPoint(x: x + 4, y: 9.4))
    p.addLine(to: CGPoint(x: x + 4, y: 14.5))
    p.move(to: CGPoint(x: x - 1.7, y: 13))
    p.addLine(to: CGPoint(x: x - 1.7, y: 21.8))
    p.move(to: CGPoint(x: x + 1.7, y: 13))
    p.addLine(to: CGPoint(x: x + 1.7, y: 21.8))
}

private func woman(_ p: inout Path, x: CGFloat) {
    p.addEllipse(in: CGRect(x: x - 2.3, y: 2.2, width: 4.6, height: 4.6))
    // A dress, wide at the bottom, and two short legs.
    p.move(to: CGPoint(x: x - 1.3, y: 9.4))
    p.addLine(to: CGPoint(x: x + 1.3, y: 9.4))
    p.addLine(to: CGPoint(x: x + 4.4, y: 17))
    p.addLine(to: CGPoint(x: x - 4.4, y: 17))
    p.closeSubpath()
    p.move(to: CGPoint(x: x - 1.5, y: 17))
    p.addLine(to: CGPoint(x: x - 1.5, y: 21.8))
    p.move(to: CGPoint(x: x + 1.5, y: 17))
    p.addLine(to: CGPoint(x: x + 1.5, y: 21.8))
}

struct ManGlyph: Shape {
    func path(in rect: CGRect) -> Path { grid(rect) { man(&$0, x: 12) } }
}

struct WomanGlyph: Shape {
    func path(in rect: CGRect) -> Path { grid(rect) { woman(&$0, x: 12) } }
}

/// The two side by side.
struct CoupleGlyph: Shape {
    func path(in rect: CGRect) -> Path { grid(rect) { man(&$0, x: 6); woman(&$0, x: 17.6) } }
}

/// A pile of three coins.
struct CoinsGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        grid(rect) { p in
            p.addEllipse(in: CGRect(x: 4, y: 3.6, width: 16, height: 5.6))
            for y in [6.4, 11.2, 16] as [CGFloat] {
                p.move(to: CGPoint(x: 4, y: y))
                p.addLine(to: CGPoint(x: 4, y: y + 1.8))
                p.addCurve(to: CGPoint(x: 20, y: y + 1.8), control1: CGPoint(x: 4, y: y + 5.6), control2: CGPoint(x: 20, y: y + 5.6))
                p.addLine(to: CGPoint(x: 20, y: y))
            }
        }
    }
}

/// A bank card: its stripe and a short line.
struct BankCardGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        grid(rect) { p in
            p.addRoundedRect(in: CGRect(x: 2.5, y: 5, width: 19, height: 14), cornerSize: CGSize(width: 2.4, height: 2.4))
            p.move(to: CGPoint(x: 2.5, y: 9.6))
            p.addLine(to: CGPoint(x: 21.5, y: 9.6))
            p.move(to: CGPoint(x: 6.2, y: 15))
            p.addLine(to: CGPoint(x: 10.5, y: 15))
        }
    }
}

/// 1.35 (his ask): a place's photo, small and round, beside its name; nothing without one.
struct PlaceThumb: View {
    let data: Data?
    var size: CGFloat = 26

    var body: some View {
        if let data, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(Circle())
                .accessibilityLabel("Place photo")
        }
    }
}

/// 1.56 (his ask): the check sheet's photos — as many as he likes, in two rows kept apart:
/// Receipts (proof of the price; "Read the receipt" reads them all) and Keepsakes (photos to
/// remember it by). Tap a photo to see it big; press and hold it to move it to the other row or remove it.
struct ShotsSection: View {
    @Binding var photos: PhotoSet
    /// Review 1.56: how many photos are still being added (Save waits).
    @Binding var busy: Int
    var onRead: (() -> Void)? = nil
    var reading = false
    var note: String? = nil

    /// Orange for receipts, pink for keepsakes (never teal: his rule).
    static func colour(_ kind: ShotKind) -> Color { kind == .receipt ? .orange : .pink }

    var body: some View {
        Section {
            ShotRow(kind: .receipt, photos: $photos, busy: $busy)
            if !photos.receipts.isEmpty, let onRead {
                Button { onRead() } label: {
                    Label(reading ? "Reading…" : "Read the receipt", systemImage: "text.viewfinder")
                        .fontWeight(.semibold)
                        .foregroundStyle(Self.colour(.receipt).opacity(reading ? 0.4 : 1))
                }
                .disabled(reading)
                .accessibilityIdentifier("entry-receipt-read")
                if let note {
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("entry-receipt-note")
                }
            }
            ShotRow(kind: .keepsake, photos: $photos, busy: $busy)
        } footer: {
            if !photos.isEmpty {
                Text("Tap a photo to see it big. Press and hold it to move it to the other row or remove it. At most \(PhotoSet.limit) photos.")
            }
        }
    }
}

/// One row: its name and count, Take photo and Choose, and its photos side by side.
struct ShotRow: View {
    let kind: ShotKind
    @Binding var photos: PhotoSet
    @Binding var busy: Int
    /// Said under the row: photos that could not be added, or the limit reached.
    @State private var trouble: String?
    @State private var libraryItems: [PhotosPickerItem] = []
    @State private var showLibrary = false
    @State private var showCamera = false
    @State private var big: BigPhoto?

    private var hasCamera: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }
    private var colour: Color { ShotsSection.colour(kind) }
    private var id: String { kind == .receipt ? "entry-receipts" : "entry-keepsakes" }
    private var shots: [Shot] { photos[kind] }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: kind == .receipt ? "receipt" : "heart")
                    Text(kind == .receipt ? "Receipts" : "Keepsakes")
                        .lineLimit(1)
                        .layoutPriority(1)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(colour)
                .fixedSize()
                if !shots.isEmpty {
                    Text("\(shots.count)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier(id + "-count")
                }
                Spacer()
                if hasCamera {
                    Button { showCamera = true } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "camera")
                            Text("Take")
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .frame(height: 30)
                        .background(Capsule().fill(colour))
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(kind == .receipt ? "Take receipt photo" : "Take keepsake photo")
                    .accessibilityIdentifier(id + "-camera")
                }
                Button {
                    if ExpensesApp.uiTesting { add(Photos.testImage) } else { showLibrary = true }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "photo.on.rectangle")
                        Text("Choose")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(colour)
                    .padding(.horizontal, 9)
                    .frame(height: 30)
                    .background(Capsule().fill(colour.opacity(0.15)))
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(kind == .receipt ? "Choose receipt photos" : "Choose keepsake photos")
                .accessibilityIdentifier(id + "-choose")
            }
            if busy > 0 {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("Adding photos…").font(.footnote).foregroundStyle(.secondary)
                }
            }
            if let trouble {
                Text(trouble).font(.footnote).foregroundStyle(.orange)
                    .accessibilityIdentifier(id + "-trouble")
            }
            if !shots.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(shots.enumerated()), id: \.element.id) { n, shot in
                            tile(shot, number: n)
                        }
                    }
                }
                .sheet(item: $big) { PhotoViewer(image: $0.image) }
            }
        }
        .listRowInsets(EdgeInsets(top: 6, leading: 14, bottom: 6, trailing: 14))
        .photosPicker(isPresented: $showLibrary, selection: $libraryItems, maxSelectionCount: 10,
                      selectionBehavior: .ordered, matching: .images)
        .onChange(of: libraryItems) { _, items in
            guard !items.isEmpty else { return }
            trouble = nil
            busy += 1
            Task {
                var failed = 0
                for item in items {
                    if photos.count >= PhotoSet.limit { put((Data(), nil)); break }   // says the limit once
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let made = await Task.detached(priority: .userInitiated, operation: { Photos.both(data: data) }).value {
                        put(made)
                    } else {
                        failed += 1
                    }
                }
                if failed > 0 && photos.count < PhotoSet.limit {
                    trouble = failed == 1 ? "1 photo could not be added. Try it again, or with an internet connection."
                                          : "\(failed) photos could not be added. Try them again, or with an internet connection."
                }
                libraryItems = []
                busy -= 1
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { image in
                add(image)
                // 1.15 (his ask): a photo taken in the app also goes to Apple Photos.
                UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
            }
            .ignoresSafeArea()
        }
    }

    private func tile(_ shot: Shot, number n: Int) -> some View {
        let other: ShotKind = kind == .receipt ? .keepsake : .receipt
        return Button {
            if let image = UIImage(data: shot.photo) { big = BigPhoto(image: image) }
        } label: {
            Group {
                if let image = UIImage(data: shot.thumb ?? shot.photo) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Color.secondary.opacity(0.2)
                }
            }
            .frame(width: 64, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(colour, lineWidth: 1.5))
        }
        // Borderless: in a list row each button then takes its own taps (plain makes the whole row one button).
        .buttonStyle(.borderless)
        .contextMenu {
            Button {
                withAnimation { photos.move(shot.id, to: other) }
            } label: {
                Label(other == .keepsake ? "Move to Keepsakes" : "Move to Receipts",
                      systemImage: other == .keepsake ? "heart" : "receipt")
            }
            Button(role: .destructive) {
                withAnimation { photos.remove(shot.id) }
            } label: {
                Label("Remove photo", systemImage: "minus.circle")
            }
        }
        .accessibilityLabel(kind == .receipt ? "Receipt photo \(n + 1)" : "Keepsake photo \(n + 1)")
        .accessibilityIdentifier("\(id)-photo-\(n)")
    }

    private func add(_ image: UIImage) {
        let made = Photos.both(image)
        guard let photo = made.photo else { trouble = "The photo could not be added."; return }
        put((photo, made.thumb))
    }

    private func put(_ made: (photo: Data, thumb: Data?)) {
        if !photos.add(Shot(photo: made.photo, thumb: made.thumb), as: kind) {
            trouble = "This expense has \(PhotoSet.limit) photos, the most it can keep. Remove one to add another."
        }
    }
}

/// A photo to show big, as a sheet item.
struct BigPhoto: Identifiable {
    let id = UUID()
    let image: UIImage
}
