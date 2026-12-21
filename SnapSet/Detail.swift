import SwiftUI

struct SettingRows: View {
    let values: Settings
    var body: some View {
        ForEach(Setting.allCases) { key in
            if let value = values[key] {
                LabeledContent(key.rawValue) {
                    Text(value).monospacedDigit().fontWeight(.medium).foregroundStyle(.primary)
                }
            }
        }
    }
}

struct Detail: View {
    @Environment(Library.self) private var library
    @Environment(Simulation.self) private var camera
    @Environment(\.dismiss) private var dismiss
    let id: String
    @State private var draft: Preset?
    @State private var deleting = false

    var body: some View {
        if let p = library.catalog.presets.first(where: { $0.id == id }) {
            List {
                Section {
                    ScenePhoto(index: p.scene).frame(height: 208)
                        .overlay {
                            LinearGradient(
                                colors: [.clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                        }
                        .overlay(alignment: .bottomLeading) {
                            Text(p.name).font(.title.bold()).foregroundStyle(.white).padding(18)
                        }
                        .overlay(alignment: .topTrailing) { FavoriteButton(preset: p).padding(6) }
                        .listRowInsets(EdgeInsets())
                    if !p.purpose.isEmpty { Text(p.purpose).font(.body).lineSpacing(4).padding(.vertical, 5) }
                }
                Section {
                    SettingRows(values: p.values)
                } header: {
                    Text("촬영 설정 · \(p.values.count)개")
                } footer: {
                    Text("추천 시작값입니다. 주변 밝기와 움직임에 맞춰 조절하세요.")
                }
                Section("촬영 팁") {
                    if !p.environment.isEmpty { LabeledContent("환경", value: p.environment) }
                    if !p.focal.isEmpty { LabeledContent("초점거리", value: p.focal) }
                    LabeledContent("삼각대", value: p.tripod ? "권장" : "선택")
                    if !p.filter.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("CPL 필터")
                            Text(p.filter).foregroundStyle(.secondary).font(.subheadline)
                        }.padding(.vertical, 4)
                    }
                }
                Section {
                    Button {
                        draft = p.copyForEditing()
                    } label: {
                        Label("복제하여 저장", systemImage: "doc.on.doc")
                    }
                    if !p.isDefault {
                        Button(role: .destructive) {
                            deleting = true
                        } label: {
                            Label("프리셋 삭제", systemImage: "trash")
                        }
                    }
                }.disabled(camera.running)
            }
            .navigationTitle(p.category.rawValue).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button(p.isDefault ? "편집 및 복제" : "편집") { draft = p.isDefault ? p.copyForEditing() : p }
                    .disabled(camera.running).accessibilityIdentifier("edit")
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 9) {
                    Text(camera.active ? "시뮬레이션 중 · 실제 카메라에는 전송하지 않습니다." : "카메라 연결 안 됨 · 이 버전은 시뮬레이션만 지원합니다.")
                        .font(.caption).foregroundStyle(.secondary)
                    Button {
                        if camera.running {
                            camera.cancel()
                        } else {
                            camera.start()
                            camera.apply(p, library: library)
                        }
                    } label: {
                        HStack {
                            if camera.running {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "play.fill")
                            }
                            Text(camera.running ? "적용 취소" : "시뮬레이션으로 적용")
                        }.font(.headline).foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 53)
                            .background(Color(red: 0.84, green: 0.26, blue: 0.04), in: Capsule())
                    }.accessibilityIdentifier("simulate")
                }.padding(.horizontal, 20).padding(.vertical, 10).background(.regularMaterial)
            }
            .toolbar(.hidden, for: .tabBar)
            .sheet(item: $draft) { value in
                Editor(draft: value) { if value.id != id { dismiss() } }
            }
            .confirmationDialog("이 프리셋을 삭제할까요?", isPresented: $deleting, titleVisibility: .visible) {
                Button("삭제", role: .destructive) {
                    if library.change({ $0.remove(id) }) { dismiss() }
                }
            }
        }
    }
}

struct Editor: View {
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State var draft: Preset
    var saved: () -> Void = {}
    @State private var showError = false
    @State private var discard = false
    private var issue: String? {
        if draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "이름을 입력하세요." }
        return draft.values.issue()
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("프리셋 이름", text: $draft.name).accessibilityIdentifier("name")
                    Picker("카테고리", selection: $draft.category) {
                        ForEach(Category.allCases, id: \.self) { c in Text(c.rawValue).tag(c) }
                    }
                    ScrollView(.horizontal) {
                        HStack {
                            ForEach(0..<15) { i in
                                Button {
                                    draft.scene = i
                                } label: {
                                    ScenePhoto(index: i).frame(width: 82, height: 58)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                        .overlay {
                                            if i == draft.scene {
                                                RoundedRectangle(cornerRadius: 10).strokeBorder(
                                                    Color.ember, lineWidth: 4)
                                            }
                                        }
                                }.buttonStyle(.plain).accessibilityLabel(i < 14 ? Preset.defaults[i].name : "카메라")
                                    .accessibilityAddTraits(i == draft.scene ? .isSelected : [])
                            }
                        }.padding(.vertical, 3)
                    }.scrollIndicators(.hidden)
                } header: {
                    Text("이름 및 대표 사진")
                }
                Section {
                    ForEach(Setting.allCases) { key in
                        Picker(
                            key.rawValue,
                            selection: Binding<String?>(
                                get: { draft.values[key] },
                                set: { draft.values[key] = $0 }
                            )
                        ) {
                            Text("제외").tag(String?.none)
                            ForEach(key.choices, id: \.self) { value in Text(value).tag(Optional(value)) }
                        }.accessibilityIdentifier("setting-" + key.rawValue)
                    }
                } header: {
                    Text("적용할 항목")
                } footer: {
                    Text(issue ?? "제외한 항목에는 값을 지정하지 않습니다. 모드에 따라 일부 항목은 자동으로 바뀔 수 있어요.")
                }
                Section("촬영 팁") {
                    TextField("촬영 목적", text: $draft.purpose, axis: .vertical)
                    TextField("추천 촬영 환경", text: $draft.environment, axis: .vertical)
                    TextField("초점거리", text: $draft.focal)
                    Toggle("삼각대 권장", isOn: $draft.tripod)
                    TextField("CPL 필터 참고사항", text: $draft.filter, axis: .vertical)
                }
            }
            .navigationTitle(library.catalog.presets.contains(where: { $0.id == draft.id }) ? "프리셋 편집" : "새 프리셋")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("취소") { discard = true } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") {
                        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        if library.upsert(draft) {
                            dismiss()
                            saved()
                        } else {
                            showError = true
                        }
                    }.disabled(issue != nil).accessibilityIdentifier("save")
                }
            }
            .interactiveDismissDisabled()
            .confirmationDialog("작성한 내용을 버릴까요?", isPresented: $discard, titleVisibility: .visible) {
                Button("버리기", role: .destructive) { dismiss() }
            }
            .alert("저장 실패", isPresented: $showError) {
                Button("확인") { library.warning = nil }
            } message: {
                Text(library.warning ?? "저장 공간을 확인하세요.")
            }
        }
    }
}
