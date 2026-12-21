import SwiftUI

extension Color {
    static let ember = Color(red: 0.98, green: 0.35, blue: 0.09)
    static let surface = Color(uiColor: .secondarySystemBackground)
}

@main
struct SnapSetApp: App {
    @State private var library: Library
    @State private var camera = Simulation()
    @State private var tab = 0

    init() {
        #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-isolatedUITest") {
                _library = State(
                    initialValue: Library(file: URL.temporaryDirectory.appending(path: UUID().uuidString)))
                return
            }
        #endif
        _library = State(initialValue: Library())
    }

    var body: some Scene {
        WindowGroup {
            TabView(selection: $tab) {
                Gallery(tab: $tab)
                    .tabItem { Label("프리셋", systemImage: "square.grid.2x2.fill") }.tag(0)
                CollectionView()
                    .tabItem { Label("보관함", systemImage: "heart.fill") }.tag(1)
                CameraView()
                    .tabItem { Label("카메라", systemImage: "camera.fill") }.tag(2)
            }
            .tint(.ember)
            .environment(library).environment(camera)
            #if DEBUG
                .preferredColorScheme(ProcessInfo.processInfo.arguments.contains("-darkUI") ? .dark : nil)
            #endif
            .alert(
                camera.result?.title ?? "",
                isPresented: Binding(
                    get: { camera.result != nil }, set: { if !$0 { camera.result = nil } }
                )
            ) {
                Button("확인") { camera.result = nil }
            } message: {
                Text(camera.result?.message ?? "")
            }
            .alert(
                "저장 오류",
                isPresented: Binding(
                    get: { library.warning != nil }, set: { if !$0 { library.warning = nil } }
                )
            ) {
                Button("닫기") { library.warning = nil }
            } message: {
                Text(library.warning ?? "")
            }
        }
    }
}

struct ScenePhoto: View {
    let index: Int
    // One bundled contact sheet. Insets exclude the seams between frames.
    @MainActor private static let images: [UIImage] = {
        guard let atlas = UIImage(named: "Scenes.png")?.cgImage else { return [] }
        let y = [0, 217, 421, 617, 814, 1024]
        return (0..<15).map { i in
            let row = i / 3
            let rect = CGRect(x: (i % 3) * 512 + 3, y: y[row] + 3, width: 506, height: y[row + 1] - y[row] - 6)
            guard let tile = atlas.cropping(to: rect) else { return UIImage() }
            return UIImage(cgImage: tile)
        }
    }()
    var body: some View {
        GeometryReader { proxy in
            if Self.images.indices.contains(index) {
                Image(uiImage: Self.images[index]).resizable().scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height).clipped()
            }
        }.accessibilityHidden(true)
    }
}

struct FavoriteButton: View {
    @Environment(Library.self) private var library
    let preset: Preset
    var body: some View {
        let saved = library.catalog.favorites.contains(preset.id)
        Button {
            library.toggle(preset.id)
        } label: {
            Image(systemName: saved ? "heart.fill" : "heart")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(saved ? Color.ember : .white)
                .frame(width: 33, height: 33).background(.black.opacity(0.32), in: Circle())
                .frame(width: 47, height: 47).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(saved ? "즐겨찾기 해제" : "즐겨찾기 추가")
        .accessibilityIdentifier("heart-\(preset.id)")
    }
}

struct PhotoCard: View {
    @Environment(Simulation.self) private var camera
    @Environment(Library.self) private var library
    let preset: Preset
    var hero = false
    var page = 0
    @ScaledMetric private var tileHeight: CGFloat = 158
    var body: some View {
        NavigationLink(value: preset.id) {
            ZStack(alignment: .bottomLeading) {
                ScenePhoto(index: preset.scene)
                LinearGradient(
                    colors: [.black.opacity(0.08), .clear, .black.opacity(0.78)],
                    startPoint: .top, endPoint: .bottom)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(preset.name).font(hero ? .title.bold() : .headline).lineLimit(2)
                        Text(preset.values.summary)
                            .font(.system(hero ? .subheadline : .caption, design: .rounded, weight: .medium))
                            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.75)
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    Spacer(minLength: 0)
                    if hero {
                        HStack(spacing: 4) {
                            ForEach(0..<3) { i in
                                Capsule().fill(.white.opacity(i == page ? 1 : 0.45))
                                    .frame(width: i == page ? 14 : 5, height: 5)
                            }
                        }.padding(.bottom, 6)
                    }
                }.padding(hero ? 19 : 13)
                if hero && !camera.active {
                    Label("추천 프리셋", systemImage: "sparkles")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 11).padding(.vertical, 7)
                        .background(.black.opacity(0.36), in: Capsule())
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(15)
                }
            }
            .foregroundStyle(.white)
            .frame(height: hero ? nil : min(tileHeight, 245))
            .clipShape(RoundedRectangle(cornerRadius: hero ? 23 : 18))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier((hero ? "feature-" : "card-") + preset.id)
        .overlay(alignment: .topTrailing) {
            FavoriteButton(preset: preset).padding(hero ? 6 : 1)
        }
        .overlay(alignment: .topLeading) {
            if camera.active {
                Button {
                    if camera.running { camera.cancel() } else { camera.apply(preset, library: library) }
                } label: {
                    Label(
                        camera.running ? "적용 취소" : "모의 적용", systemImage: camera.running ? "stop.fill" : "play.fill"
                    )
                    .font(.caption2.bold()).foregroundStyle(.white).lineLimit(1)
                    .padding(.horizontal, 10).padding(.vertical, 8)
                    .background(.black.opacity(0.62), in: Capsule())
                    .frame(minHeight: 44).contentShape(Rectangle())
                }.buttonStyle(.plain).padding(.leading, 10).padding(.top, 3)
                    .accessibilityIdentifier("quick-" + preset.id)
            }
        }
    }
}

struct CardGrid: View {
    let presets: [Preset]
    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: type.isAccessibilitySize ? 1 : 2),
            spacing: 12
        ) {
            ForEach(presets) { p in PhotoCard(preset: p) }
        }
    }
}

struct Gallery: View {
    @Environment(Library.self) private var library
    @Environment(Simulation.self) private var camera
    @Binding var tab: Int
    @State private var selected = "전체"
    @State private var query = ""
    @State private var searching = false
    @FocusState private var focused: Bool
    @State private var editing: Preset?
    @State private var page = 0
    @ScaledMetric private var heroHeight: CGFloat = 212

    private var filtered: [Preset] {
        library.catalog.presets.filter { p in
            (selected == "전체" || selected == p.category.rawValue || (selected == "내 프리셋" && !p.isDefault))
                && (query.isEmpty
                    || [p.name, p.category.rawValue, p.environment, p.purpose].joined(separator: " ")
                        .localizedCaseInsensitiveContains(query))
        }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 7) {
                        Image(systemName: "camera.aperture").font(.title).foregroundStyle(Color.ember)
                        Text("SnapSet").font(.system(size: 30, weight: .bold, design: .rounded)).tracking(-1)
                        Spacer()
                        Button {
                            tab = 2
                        } label: {
                            HStack(spacing: 6) {
                                Circle().fill(camera.active ? Color.ember : Color.secondary).frame(
                                    width: 7, height: 7)
                                Text(camera.active ? "시뮬레이션" : "연결 안 됨").font(.caption.weight(.semibold))
                                Image(systemName: "chevron.right").font(.caption2.bold())
                            }.foregroundStyle(.primary).padding(.horizontal, 12).padding(.vertical, 9)
                                .background(Color.surface, in: Capsule()).frame(minHeight: 44)
                        }.buttonStyle(.plain)
                    }.padding(.horizontal, 20).padding(.vertical, 12)
                    if camera.active {
                        Button {
                            tab = 2
                        } label: {
                            HStack {
                                Image(systemName: "camera.fill").foregroundStyle(Color.ember)
                                Text(camera.applied?.name ?? "모의 카메라").lineLimit(1)
                                Spacer()
                                Text(camera.values.summary).foregroundStyle(.secondary).lineLimit(1)
                            }.font(.footnote.weight(.medium)).padding(13)
                                .background(Color.surface, in: RoundedRectangle(cornerRadius: 15))
                        }.buttonStyle(.plain).padding(.horizontal, 20).padding(.bottom, 14)
                    }
                    if !searching {
                        TabView(selection: $page) {
                            ForEach(Array([0, 3, 7].enumerated()), id: \.offset) { i, index in
                                PhotoCard(preset: Preset.defaults[index], hero: true, page: i)
                                    .padding(.horizontal, 20).tag(i)
                            }
                        }.tabViewStyle(.page(indexDisplayMode: .never)).frame(height: min(heroHeight, 310))
                            .padding(.bottom, 18)
                    }
                    HStack(spacing: 0) {
                        Text("프리셋").font(.title2.bold())
                        Text("\(filtered.count)").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                            .padding(.leading, 7)
                        Spacer()
                        Button {
                            searching.toggle()
                            if !searching { query = "" } else { focused = true }
                        } label: {
                            Image(systemName: searching ? "xmark" : "magnifyingglass").font(
                                .title3.weight(.medium)
                            )
                            .frame(width: 44, height: 44)
                        }.accessibilityLabel(searching ? "검색 닫기" : "검색").foregroundStyle(.primary)
                        Button {
                            editing = Preset()
                        } label: {
                            Image(systemName: "plus").font(.headline.bold()).foregroundStyle(.white)
                                .frame(width: 33, height: 33).background(Color.ember, in: Circle())
                                .frame(width: 44, height: 44)
                        }.accessibilityLabel("프리셋 만들기").accessibilityIdentifier("create")
                    }.padding(.leading, 20).padding(.trailing, 14)
                    if searching {
                        TextField("이름이나 촬영 환경 검색", text: $query)
                            .focused($focused).submitLabel(.search).padding(12)
                            .background(Color.surface, in: RoundedRectangle(cornerRadius: 13))
                            .padding(.horizontal, 20).padding(.vertical, 6)
                    }
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(["전체", "내 프리셋"] + Category.allCases.map(\.rawValue), id: \.self) { name in
                                let chosen = name == selected
                                Button {
                                    selected = name
                                } label: {
                                    Text(name).font(.subheadline.weight(.semibold))
                                        .foregroundStyle(chosen ? Color(uiColor: .systemBackground) : .primary)
                                        .padding(.horizontal, 16).padding(.vertical, 9)
                                        .background(chosen ? Color.primary : Color.surface, in: Capsule())
                                        .frame(minHeight: 44)
                                }.buttonStyle(.plain).accessibilityAddTraits(chosen ? .isSelected : [])
                            }
                        }.padding(.horizontal, 20)
                    }.scrollIndicators(.hidden).padding(.top, 5).padding(.bottom, 11)
                    if filtered.isEmpty {
                        ContentUnavailableView(
                            query.isEmpty ? "저장한 프리셋이 없어요" : "검색 결과가 없어요",
                            systemImage: "slider.horizontal.3", description: Text("조건을 바꾸거나 + 버튼으로 새 프리셋을 만드세요."))
                    }
                    CardGrid(presets: filtered).padding(.horizontal, 20).padding(.bottom, 30)
                }
            }.scrollIndicators(.hidden).scrollDismissesKeyboard(.interactively)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: String.self) { Detail(id: $0) }
                .sheet(item: $editing) { p in
                    Editor(draft: p) {
                        selected = "내 프리셋"
                        query = ""
                        searching = false
                    }
                }
        }
    }
}

struct CollectionView: View {
    @Environment(Library.self) private var library
    @State private var sort = false
    var body: some View {
        let c = library.catalog
        let favorites = c.presets.filter { c.favorites.contains($0.id) }
        let recent = c.recent.compactMap { id in c.presets.first { $0.id == id } }
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 17) {
                    Text("즐겨찾기").font(.title2.bold())
                    if favorites.isEmpty {
                        ContentUnavailableView(
                            "아직 즐겨찾기가 없어요", systemImage: "heart",
                            description: Text("사진의 하트를 눌러 자주 쓰는 프리셋을 모아보세요."))
                    } else {
                        CardGrid(presets: favorites)
                    }
                    if !recent.isEmpty {
                        Text("최근 시뮬레이션").font(.title2.bold()).padding(.top)
                        CardGrid(presets: recent)
                    }
                }.padding(20)
            }.navigationTitle("보관함")
                .navigationDestination(for: String.self) { Detail(id: $0) }
                .toolbar { Button("순서 변경") { sort = true } }
                .sheet(isPresented: $sort) {
                    NavigationStack {
                        List {
                            ForEach(c.presets) { p in Text(p.name) }
                                .onMove { from, to in
                                    library.change { $0.presets.move(fromOffsets: from, toOffset: to) }
                                }
                        }.environment(\.editMode, .constant(.active))
                            .navigationTitle("프리셋 순서").navigationBarTitleDisplayMode(.inline)
                            .toolbar { Button("완료") { sort = false } }
                    }
                }
        }
    }
}
