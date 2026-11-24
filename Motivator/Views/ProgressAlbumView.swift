import SwiftUI
import PhotosUI

struct ProgressAlbumView: View {
    @EnvironmentObject private var store: PhotoStore

    @State private var pickerItem: PhotosPickerItem?
    @State private var kind: PhotoKind = .current
    @State private var viewing: ProgressPhoto?
    @State private var errorText: String?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    howFarCard
                    if store.photos.count >= 2 { compareCard }
                    addCard
                    if !store.photos.isEmpty { gridSection }
                    privacyNote
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("How far you've come")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $viewing) { photo in PhotoViewer(photo: photo) }
            .alert("Couldn't save that photo", isPresented: Binding(
                get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorText ?? "")
            }
        }
    }

    // MARK: - Cards

    private var howFarCard: some View {
        Card("Your journey", symbol: "figure.walk") {
            if let days = store.daysSinceStart {
                Text("Day \(days)").font(.largeTitle.bold())
                if let m = store.reachedMilestone {
                    Label(m.title, systemImage: "rosette").font(.headline).foregroundColor(.accentColor)
                    Text(m.message).font(.subheadline)
                } else {
                    Text("Your first photo is your starting line. Every day of effort from here is the story.")
                        .font(.subheadline)
                }
                if let next = store.nextMilestone {
                    Text("Next milestone: \(next.title) (day \(next.days))")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            } else {
                Text("Add a starting photo whenever you feel ready. It's private, and it's only for you.")
                    .font(.subheadline)
            }
            Text("Photos are one lens. Your energy, sleep, and consistency count too.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var compareCard: some View {
        Card("Then and now", symbol: "arrow.left.arrow.right") {
            if let a = store.baseline, let b = store.latest, a.id != b.id {
                HStack(spacing: 10) {
                    compareColumn(a, label: "Start")
                    compareColumn(b, label: "Now")
                }
            }
        }
    }

    private func compareColumn(_ photo: ProgressPhoto, label: String) -> some View {
        VStack(spacing: 6) {
            FileImage(url: store.url(for: photo), maxPixel: 800)
                .frame(height: 220)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            Text("\(label) · \(photo.date.formatted(date: .abbreviated, time: .omitted))")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var addCard: some View {
        Card("Add a photo", symbol: "plus.circle") {
            Picker("Type", selection: $kind) {
                ForEach(PhotoKind.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)

            PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                Label("Choose from library", systemImage: "photo.on.rectangle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .onChange(of: pickerItem) { item in
                guard let item else { return }
                Task {
                    let data = try? await item.loadTransferable(type: Data.self)
                    if let data, store.add(imageData: data, kind: kind) {
                        // saved
                    } else {
                        errorText = "Please try a different photo."
                    }
                    pickerItem = nil
                }
            }
        }
    }

    private var gridSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Album").font(.headline)
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(store.photos.reversed()) { photo in
                    Button { viewing = photo } label: {
                        ZStack(alignment: .bottomLeading) {
                            GeometryReader { geo in
                                FileImage(url: store.url(for: photo), maxPixel: 400)
                                    .frame(width: geo.size.width, height: geo.size.width)
                                    .clipped()
                            }
                            .aspectRatio(1, contentMode: .fit)
                            Text(photo.kind.title)
                                .font(.caption2.bold())
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(.ultraThinMaterial, in: Capsule())
                                .padding(4)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) { store.delete(photo) } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    private var privacyNote: some View {
        Label("Stored only on this iPhone, encrypted when locked, and left out of backups. Never uploaded.",
              systemImage: "lock.fill")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct PhotoViewer: View {
    @EnvironmentObject private var store: PhotoStore
    @Environment(\.dismiss) private var dismiss
    let photo: ProgressPhoto

    var body: some View {
        NavigationStack {
            FileImage(url: store.url(for: photo), maxPixel: 2000, contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)
                .navigationTitle(photo.date.formatted(date: .abbreviated, time: .omitted))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                    ToolbarItem(placement: .destructiveAction) {
                        Button(role: .destructive) {
                            store.delete(photo)
                            dismiss()
                        } label: { Image(systemName: "trash") }
                    }
                }
        }
    }
}
