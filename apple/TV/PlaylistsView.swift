import SwiftUI

// Playlists of paintings, made and changed from the couch. They are kept with the layout on
// the server, so a playlist made here is on every screen, and one made on the web is here.

extension AppModel {
    /// Change the playlists as the server holds them.
    func editPlaylists(_ change: @escaping (inout [[String: Any]]) -> Void) {
        editStandby { standby in
            var playlists = standby["playlists"] as? [[String: Any]] ?? []
            change(&playlists)
            standby["playlists"] = playlists
        }
    }
}

/// Every playlist, and the way to make another.
struct PlaylistsScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let playlists = model.layout?.standby.playlists ?? []
        List {
            if playlists.isEmpty {
                Text("A playlist is a set of paintings you choose. It shows on the Art face on every screen.")
                    .foregroundStyle(.secondary)
            }
            ForEach(playlists) { playlist in
                NavigationLink {
                    PlaylistEditor(id: playlist.id)
                } label: {
                    LabeledContent(playlist.name, value: playlist.works.count == 1 ? "1 painting" : "\(playlist.works.count) paintings")
                }
            }
            Button {
                let id = String(UUID().uuidString.lowercased().prefix(8))
                let name = "Playlist \(playlists.count + 1)"
                model.editPlaylists { $0.append(["id": id, "name": name, "works": [[String: Any]]()]) }
            } label: {
                Label("New playlist", systemImage: "plus")
            }
        }
        .navigationTitle("Playlists")
    }
}

/// One playlist: its name, whether the Art face shows it, and the paintings in it. Browse a
/// collection and press a painting to add it; press again to take it out.
struct PlaylistEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let id: String

    @State private var source = "all"
    @State private var collections: [ArtCollection] = []
    @State private var found: [Artwork] = []
    @State private var name = ""
    @State private var deleting = false

    private var playlist: Playlist? { model.layout?.standby.playlists.first { $0.id == id } }

    var body: some View {
        let chosen = Set(playlist?.works.map(\.image) ?? [])
        let shown = source == "mine" ? (playlist?.works ?? []) : found
        let showing = model.layout?.standby.artCollection == "playlist:\(id)"
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                HStack(spacing: 24) {
                    TextField("Name", text: $name)
                        .onSubmit {
                            let wanted = name.trimmingCharacters(in: .whitespaces)
                            guard !wanted.isEmpty else { return }
                            change { $0["name"] = wanted }
                        }
                        .frame(width: 620)
                    Button(showing ? "Showing on the Art face" : "Show on the Art face") {
                        let value = "playlist:\(id)"
                        model.editStandby { standby in
                            var faces = standby["faces"] as? [String: Any] ?? [:]
                            var art = faces["art"] as? [String: Any] ?? [:]
                            art["art"] = value
                            faces["art"] = art
                            standby["faces"] = faces
                        }
                    }
                    .disabled(showing || (playlist?.works.isEmpty ?? true))
                    Button("Delete", role: .destructive) { deleting = true }
                }
                .focusSection()

                ScrollView(.horizontal) {
                    HStack(spacing: 18) {
                        chip("In this playlist (\(playlist?.works.count ?? 0))", "mine")
                        ForEach(collections.filter { !$0.id.hasPrefix("playlist:") }) { chip($0.name, $0.id) }
                    }
                    .padding(.vertical, 14)
                    .padding(.horizontal, 6)
                }
                .focusSection()

                if shown.isEmpty {
                    Text(source == "mine" ? "Nothing in this playlist yet. Choose a collection above and press paintings to add them." : "Fetching paintings…")
                        .font(.system(size: 30)).foregroundStyle(.secondary)
                        .padding(.vertical, 40)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(320), spacing: 34), count: 5), alignment: .leading, spacing: 44) {
                    ForEach(shown, id: \.image) { work in
                        Button {
                            toggle(work, isIn: chosen.contains(work.image))
                        } label: {
                            thumbnail(work)
                                .overlay(alignment: .topTrailing) {
                                    Image(systemName: chosen.contains(work.image) ? "checkmark.circle.fill" : "plus.circle.fill")
                                        .font(.system(size: 40))
                                        .foregroundStyle(.white, chosen.contains(work.image) ? Color.blue : Color.black.opacity(0.55))
                                        .padding(10)
                                }
                                .overlay(alignment: .bottomLeading) {
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(work.title).font(.system(size: 21, weight: .bold)).lineLimit(1)
                                        Text(work.artist).font(.system(size: 18)).lineLimit(1).opacity(0.85)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(LinearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .top, endPoint: .bottom))
                                }
                        }
                        .buttonStyle(.card)
                    }
                }
                .focusSection()
            }
            .padding(.horizontal, 70)
            .padding(.vertical, 40)
        }
        .navigationTitle(playlist?.name ?? "Playlist")
        .onAppear { name = playlist?.name ?? "" }
        .task {
            if let api = model.api { collections = (try? await api.artCollections()) ?? [] }
        }
        .task(id: source) {
            guard source != "mine", let api = model.api else { return }
            found = []
            found = (try? await api.artworks(source)) ?? []
        }
        .alert("Delete \(playlist?.name ?? "this playlist")?", isPresented: $deleting) {
            Button("Delete", role: .destructive) {
                let gone = id
                if showing {
                    model.editStandby { standby in
                        var faces = standby["faces"] as? [String: Any] ?? [:]
                        var art = faces["art"] as? [String: Any] ?? [:]
                        art["art"] = "all"
                        faces["art"] = art
                        standby["faces"] = faces
                    }
                }
                model.editPlaylists { $0.removeAll { ($0["id"] as? String) == gone } }
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func chip(_ title: String, _ value: String) -> some View {
        Button {
            source = value
        } label: {
            Text(title)
                .font(.system(size: 26, weight: .semibold))
                .padding(.horizontal, 8)
        }
        .tint(source == value ? .blue : nil)
        .buttonStyle(.borderedProminent)
    }

    /// A small copy of the painting: from Hearth, or in the demo from the museum.
    private func thumbnail(_ work: Artwork) -> some View {
        let address = model.api.flatMap { $0.demo == nil ? $0.url("api/art/image", ["u": work.image, "w": "480"]) : nil }
            ?? URL(string: work.image.replacingOccurrences(of: "/original/", with: "/web-large/"))
        return AsyncImage(url: address) { phase in
            if let image = phase.image {
                image.resizable().aspectRatio(contentMode: .fill)
            } else {
                Color.white.opacity(0.08)
            }
        }
        .frame(width: 320, height: 220)
        .clipped()
    }

    private func change(_ edit: @escaping (inout [String: Any]) -> Void) {
        let mine = id
        model.editPlaylists { playlists in
            guard let index = playlists.firstIndex(where: { ($0["id"] as? String) == mine }) else { return }
            edit(&playlists[index])
        }
    }

    private func toggle(_ work: Artwork, isIn: Bool) {
        model.touch()
        change { playlist in
            var works = playlist["works"] as? [[String: Any]] ?? []
            if isIn {
                works.removeAll { ($0["image"] as? String) == work.image }
            } else {
                var entry: [String: Any] = ["title": work.title, "artist": work.artist, "date": work.date, "image": work.image, "link": work.link ?? ""]
                if let ratio = work.ratio { entry["ratio"] = ratio }
                works.append(entry)
            }
            playlist["works"] = works
        }
    }
}
