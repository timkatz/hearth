import SwiftUI

// Profiles on the television: who this is, where the screen is, and each person's choices.
// The layouts themselves are on the server; this screen only remembers whose to ask for.

/// A person's picture: their photograph, a character they chose, or their initial.
struct Avatar: View {
    @Environment(AppModel.self) private var model
    let person: People.Person
    var size: CGFloat = 220

    private static let colors: [UInt32] = [0x5E5CE6, 0xFF9F0A, 0x30D158, 0xFF375F, 0x64D2FF, 0xBF5AF2, 0xFFD60A, 0xAC8E68]

    var body: some View {
        let color = Color(hex: Self.colors[person.id.unicodeScalars.reduce(0) { $0 + Int($1.value) } % Self.colors.count])
        ZStack {
            Circle().fill(color.gradient)
            if let photo = person.photo, let api = model.api {
                AsyncImage(url: api.url("api/profiles/photo/\(person.id)", ["v": String(Int(photo))])) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.clear
                }
            } else if let avatar = person.avatar, avatar.hasPrefix("art:"), let api = model.api {
                // one of Hearth's own characters, drawn by the server
                AsyncImage(url: api.url("api/profiles/art/\(avatar.dropFirst(4)).png")) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.clear
                }
            } else if let character = person.avatar, !character.isEmpty {
                Text(character).font(.system(size: size * 0.56))
            } else {
                Text(person.name.prefix(1).uppercased()).font(.system(size: size * 0.42, weight: .bold, design: .rounded)).foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

/// "Who's this?" Everyone who uses Hearth, to choose between with the remote.
struct ProfilePicker: View {
    @Environment(AppModel.self) private var model
    @State private var asking: People.Person?
    @State private var pin = ""
    @State private var wrong = false

    var body: some View {
        let people = model.people?.people ?? []
        ZStack {
            RadialGradient(colors: [Color(hex: 0x23243A), Color(hex: 0x0B0B12)], center: .top, startRadius: 0, endRadius: 1400).ignoresSafeArea()
            VStack(spacing: 70) {
                Text("Who's this?").font(.system(size: 76, weight: .bold))
                ScrollView(.horizontal) {
                    HStack(spacing: 56) {
                        ForEach(people) { person in
                            face(person.name, chosen: model.person == person.id, locked: person.locked) {
                                Avatar(person: person)
                            } action: {
                                if person.locked && !model.hasKey(for: person.id) {
                                    pin = ""
                                    wrong = false
                                    asking = person
                                } else {
                                    enter(person.id)
                                }
                            }
                        }
                        face("Everyone", chosen: false, locked: false) {
                            ZStack {
                                Circle().fill(.white.opacity(0.12))
                                Image(systemName: "house.fill").font(.system(size: 80)).foregroundStyle(.white.opacity(0.85))
                            }
                            .frame(width: 220, height: 220)
                        } action: {
                            enter(nil)
                        }
                    }
                    .padding(.horizontal, 90)
                    .padding(.vertical, 40)
                }
                .scrollClipDisabled()
            }
        }
        .alert("\(asking?.name ?? "")'s PIN", isPresented: Binding(get: { asking != nil }, set: { if !$0 { asking = nil } })) {
            SecureField("PIN", text: $pin).keyboardType(.numberPad)
            Button("Open") {
                guard let person = asking else { return }
                Task {
                    if await model.unlock(person.id, pin: pin) { enter(person.id) } else { wrong = true }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Enter the PIN to use this profile here.")
        }
        .alert("That PIN isn't right.", isPresented: $wrong) { Button("OK", role: .cancel) {} }
        .onExitCommand { if UserDefaults.standard.bool(forKey: "hearth.asked") { model.choosingProfile = false } }
    }

    private func enter(_ person: String?) {
        Task {
            await model.choose(person: person)
            model.choosingProfile = false
        }
    }

    private func face<Picture: View>(_ name: String, chosen: Bool, locked: Bool, @ViewBuilder picture: () -> Picture, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 22) {
                picture()
                    .overlay(alignment: .bottomTrailing) {
                        if locked { Image(systemName: "lock.fill").font(.system(size: 26, weight: .bold)).padding(12).background(.black.opacity(0.75), in: Circle()) }
                    }
                    .overlay { if chosen { Circle().strokeBorder(.white, lineWidth: 6).padding(-12) } }
                Text(name).font(.system(size: 34, weight: .semibold))
            }
            .padding(24)
        }
        .buttonStyle(.card)
    }
}

/// Profiles in Settings: switch, say where this television is, and this person's choices.
struct ProfileScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var pin = ""
    @State private var newPerson = ""
    @State private var newPlace = ""
    @State private var note: String?

    /// Characters for a picture, in sets. They are emoji: nothing is taken from a film's or
    /// a comic's own artwork.
    static let characterSets: [(name: String, characters: [String])] = [
        ("Space", ["🧑‍🚀", "👩‍🚀", "👨‍🚀", "👽", "🛸", "🚀", "🛰️", "🪐", "🌌", "☄️", "🌠", "🌙", "🪨", "🕷️", "🔭", "🧪"]),
        ("Heroes", ["🦸", "🦸‍♀️", "🦸‍♂️", "🦹", "🦹‍♀️", "🥷", "🕷️", "🕸️", "🛡️", "🔨", "⚡️", "🏹", "🦇", "🐜", "🦝", "🌳", "🐆", "🧲", "💎", "🔥"]),
        ("Fantasy", ["🧙", "🧙‍♀️", "🧝", "🧝‍♀️", "🧛", "🧜‍♀️", "🧚", "🐉", "🦄", "🧞", "🧟", "👑", "🗡️", "🏰", "🔮", "👻"]),
        ("Bricks and toys", ["🧱", "🏗️", "🧸", "🪀", "🎲", "🧩", "🚂", "🏎️", "🚓", "🚒", "🚁", "⛵️", "🏴‍☠️", "🤠", "👷", "🧑‍🚒"]),
        ("Animals", ["🦊", "🐼", "🦁", "🐯", "🐸", "🐙", "🐧", "🦉", "🐶", "🐱", "🐰", "🐻", "🐨", "🐵", "🦖", "🐳", "🦋", "🦈", "🐺", "🦥"]),
        ("Things", ["🤖", "👾", "🎸", "⚽️", "🏀", "🎮", "🎨", "📚", "🍕", "🌈", "🌻", "⛰️", "🏄", "🎧", "🎹", "☕️"]),
    ]

    var body: some View {
        let people = model.people?.people ?? []
        let places = model.people?.places ?? []
        let me = people.first { $0.id == model.person }
        List {
            Section {
                Button("Switch profile…") {
                    dismiss()
                    model.choosingProfile = true
                }
                .disabled(people.isEmpty)
                Choice("This Apple TV is in", selection: Binding(get: { model.place ?? "" }, set: { value in Task { await model.choose(place: value.isEmpty ? nil : value) } }), options: [("", "No particular place")] + places.map { ($0.id, $0.name) })
            } header: {
                Text(me.map { "\($0.name)'s layout" } ?? "Everyone: the home's shared layout")
            } footer: {
                if let note { Text(note) }
            }
            if let me {
                Section("\(me.name)'s picture") {
                    NavigationLink("Choose a character") { CharacterPicker(person: me) }
                    Text("A photograph can be added from a browser, in Hearth's Settings.").foregroundStyle(.secondary)
                }
                if !places.isEmpty {
                    Section("\(me.name)'s layout in each place") {
                        ForEach(places) { place in
                            Choice("In the \(place.name)", selection: Binding(get: { me.own.contains(place.id) ? "own" : "mirror" }, set: { mode in
                                Task { note = await model.editPeople(["do": "place-mode", "person": me.id, "place": place.id, "mode": mode]) }
                            }), options: [("mirror", "Mirror \(me.name)'s layout"), ("own", "Its own layout")])
                        }
                    }
                }
                Section("PIN") {
                    SecureField(me.locked ? "A new PIN" : "Four to eight digits", text: $pin).keyboardType(.numberPad)
                    Button(me.locked && pin.isEmpty ? "Remove the PIN" : "Set the PIN") {
                        Task {
                            note = await model.editPeople(["do": "set-pin", "person": me.id, "pin": pin])
                            pin = ""
                        }
                    }
                    .disabled(!me.locked && pin.count < 4)
                }
            }
            Section("People and places") {
                TextField("Add a person", text: $newPerson).onSubmit {
                    let name = newPerson.trimmingCharacters(in: .whitespaces)
                    guard !name.isEmpty else { return }
                    Task {
                        note = await model.editPeople(["do": "add-person", "name": name])
                        newPerson = ""
                    }
                }
                TextField("Add a place (a room with a screen)", text: $newPlace).onSubmit {
                    let name = newPlace.trimmingCharacters(in: .whitespaces)
                    guard !name.isEmpty else { return }
                    Task {
                        note = await model.editPeople(["do": "add-place", "name": name])
                        newPlace = ""
                    }
                }
            }
        }
        .navigationTitle("Profile")
    }
}

/// Characters for a person's picture.
private struct CharacterPicker: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let person: People.Person
    @State private var originals: [ArtCollection] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                if !originals.isEmpty {
                    Text("Hearth originals").font(.system(size: 34, weight: .bold))
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(200), spacing: 34), count: 7), alignment: .leading, spacing: 46) {
                        ForEach(originals) { original in
                            Button {
                                Task {
                                    _ = await model.editPeople(["do": "set-avatar", "person": person.id, "avatar": "art:\(original.id)"])
                                    dismiss()
                                }
                            } label: {
                                AsyncImage(url: model.api?.url("api/profiles/art/\(original.id).png")) { image in
                                    image.resizable().aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    Color.white.opacity(0.08)
                                }
                                .frame(width: 200, height: 200)
                                .clipShape(Circle())
                            }
                            .buttonStyle(.card)
                            .overlay(alignment: .bottom) { Text(original.name).font(.system(size: 22, weight: .semibold)).offset(y: 34).allowsHitTesting(false) }
                        }
                    }
                    .padding(.bottom, 40)
                    .focusSection()
                }
                ForEach(ProfileScreen.characterSets, id: \.name) { set in
                    Text(set.name).font(.system(size: 34, weight: .bold))
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(160), spacing: 30), count: 9), alignment: .leading, spacing: 34) {
                        ForEach(set.characters, id: \.self) { character in
                            choice(character)
                        }
                    }
                    .padding(.bottom, 20)
                    .focusSection()
                }
                Text("Or their initial").font(.system(size: 34, weight: .bold))
                choice("")
                Text("For a particular character, add a photograph of it from a browser.").font(.system(size: 26)).foregroundStyle(.secondary)
            }
            .padding(60)
        }
        .navigationTitle("\(person.name)'s picture")
        .task { originals = (try? await model.api?.originals()) ?? [] }
    }

    private func choice(_ character: String) -> some View {
        Button {
            Task {
                _ = await model.editPeople(["do": "set-avatar", "person": person.id, "avatar": character])
                dismiss()
            }
        } label: {
            Text(character.isEmpty ? String(person.name.prefix(1)).uppercased() : character)
                .font(.system(size: character.isEmpty ? 60 : 84, weight: .bold, design: .rounded))
                .frame(width: 160, height: 160)
        }
        .buttonStyle(.card)
    }
}
