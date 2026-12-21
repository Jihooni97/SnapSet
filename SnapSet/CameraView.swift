import SwiftUI

struct CameraView: View {
    @Environment(Simulation.self) private var camera
    @Environment(Library.self) private var library
    @State private var draft: Preset?
    @State private var reset = false

    var body: some View {
        @Bindable var demo = camera
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 15) {
                        Image(systemName: "camera.fill").font(.title).foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Sony α7C II").font(.headline)
                            Text("FE 16–35mm F2.8 GM II").font(.caption).foregroundStyle(.secondary)
                        }
                    }.padding(.vertical, 8)
                    LabeledContent("실제 연결", value: "연결 안 됨")
                    LabeledContent("펌웨어", value: "미확인")
                } header: {
                    Text("대상 장비")
                } footer: {
                    Text("실제 연결과 다이얼 등록은 아직 지원하지 않습니다. 앱은 카메라로 데이터를 전송하지 않습니다.")
                }
                Section {
                    Toggle(
                        "시뮬레이션",
                        isOn: Binding(get: { camera.active }, set: { $0 ? camera.start() : camera.stop() })
                    )
                    .disabled(camera.running).tint(.ember)
                    if camera.active {
                        LabeledContent("적용 프리셋", value: camera.applied?.name ?? "없음")
                        Toggle("두 번째 설정 실패 재현", isOn: $demo.simulateFailure).disabled(camera.running)
                        if camera.running { Button("적용 취소", role: .destructive) { camera.cancel() } }
                        if camera.canRestore {
                            Button("이전 모의 설정 복원") { camera.restore() }
                        }
                    }
                } footer: {
                    Text("시뮬레이션은 이 기기에서만 동작합니다. 종료하면 모의 설정이 초기화됩니다.")
                }
                if camera.active {
                    Section("현재 모의 설정") {
                        SettingRows(values: camera.values)
                        Button("이 설정으로 새 프리셋 만들기") {
                            draft = Preset(name: "모의 설정 사본", values: camera.values)
                        }.disabled(camera.running)
                    }
                }
                Section("데이터 관리") {
                    LabeledContent("내 프리셋", value: "\(library.catalog.presets.filter { !$0.isDefault }.count)개")
                    Button("기본 프리셋 순서 복원") { reset = true }
                    Button("최근 시뮬레이션 기록 지우기", role: .destructive) {
                        library.change { $0.recent = [] }
                    }.disabled(library.catalog.recent.isEmpty)
                }
                Section {
                    LabeledContent("SnapSet", value: "0.1.0")
                } footer: {
                    Text("대표 사진은 AI로 생성한 촬영 예시입니다. 프리셋과 즐겨찾기는 이 기기에만 저장됩니다.")
                }
            }.navigationTitle("카메라")
                .sheet(item: $draft) { Editor(draft: $0) }
                .confirmationDialog(
                    "내 프리셋은 유지하고 기본 14개를 원래 순서로 정리할까요?", isPresented: $reset, titleVisibility: .visible
                ) {
                    Button("복원") { library.change { $0.restore() } }
                }
        }
    }
}
