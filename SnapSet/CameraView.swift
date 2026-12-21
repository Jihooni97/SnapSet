import SwiftUI

struct CameraView: View {
    @Environment(Simulation.self) private var camera
    @Environment(Library.self) private var library
    @State private var draft: Preset?
    @State private var reset = false
    @State private var discovery = CameraDiscovery()
    @State private var wireless = false

    var body: some View {
        @Bindable var demo = camera
        NavigationStack {
            List {
                Section {
                    Button {
                        wireless = true
                    } label: {
                        Label("실제 무선 카메라 검색", systemImage: "wifi")
                    }
                    LabeledContent("카메라 제어", value: "연결 안 됨")
                } header: {
                    Text("실제 카메라 연결")
                } footer: {
                    Text("SSH 탐색 및 접근 인증을 시험할 수 있습니다. 기종 조회와 카메라 제어는 장비 확인 예정입니다.")
                }
                Section {
                    if !camera.active {
                        Button {
                            Task { await discovery.search() }
                        } label: {
                            Label("모의 카메라 검색", systemImage: "magnifyingglass")
                        }
                        .disabled(discovery.state == .searching)
                        .accessibilityIdentifier("discover-cameras")
                        switch discovery.state {
                        case .idle:
                            EmptyView()
                        case .searching:
                            ProgressView("주변 모의 카메라 검색 중…")
                        case .results(let devices):
                            if devices.isEmpty {
                                Text("발견된 모의 카메라가 없습니다.").foregroundStyle(.secondary)
                            }
                            ForEach(devices) { device in
                                Button {
                                    camera.start(device: device)
                                } label: {
                                    HStack {
                                        Image(systemName: "camera.fill").foregroundStyle(.secondary)
                                        VStack(alignment: .leading) {
                                            Text(device.name).foregroundStyle(.primary)
                                            Text("모의 발견 기기").font(.caption).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Text("연결").font(.subheadline)
                                    }
                                }
                                .accessibilityIdentifier("connect-\(device.id)")
                            }
                        case .failed:
                            Text("모의 검색 실패. 다시 검색해 주세요.").foregroundStyle(.secondary)
                        }
                    } else if let device = camera.detectedCamera {
                        LabeledContent("인식된 기종", value: device.name)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("인식된 기종")
                            .accessibilityValue(device.name)
                            .accessibilityIdentifier("recognized-model")
                        LabeledContent("연결 상태", value: "모의 연결됨")
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("연결 상태")
                            .accessibilityValue("모의 연결됨")
                            .accessibilityIdentifier("demo-connection-status")
                        LabeledContent("펌웨어", value: device.firmware ?? "미확인")
                    } else {
                        LabeledContent("연결 상태", value: "로컬 시뮬레이션")
                    }
                } header: {
                    Text("자동 탐색 · 시뮬레이션")
                } footer: {
                    Text("기종을 미리 선택하지 않고 검색된 기기를 연결하는 흐름을 체험할 수 있습니다.")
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
                .sheet(isPresented: $wireless) { WirelessCameraView() }
                .confirmationDialog(
                    "내 프리셋은 유지하고 기본 14개를 원래 순서로 정리할까요?", isPresented: $reset, titleVisibility: .visible
                ) {
                    Button("복원") { library.change { $0.restore() } }
                }
        }
    }
}
