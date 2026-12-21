import SwiftUI

struct WirelessCameraView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var discovery = WirelessDiscovery()
    @State private var selected: WirelessCandidate?
    @State private var address = ""
    @State private var port = "22"

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        discovery.start()
                    } label: {
                        Label("주변 기기 다시 검색", systemImage: "magnifyingglass")
                    }.disabled(discovery.scanning)
                    if discovery.scanning {
                        ProgressView("같은 네트워크의 카메라 후보 검색 중…")
                        Button("검색 중지") { discovery.stop() }
                    }
                    ForEach(discovery.candidates) { candidate in
                        if candidate.supportsSSH {
                            Button {
                                discovery.stop()
                                selected = candidate
                            } label: {
                                candidateRow(candidate, detail: "SSH 기기 · 카메라 기종 미확인")
                            }
                        } else {
                            candidateRow(candidate, detail: "PTP 기기 · 아래 IP 직접 연결에서 접근 인증")
                        }
                    }
                    if let message = discovery.message {
                        Text(message).font(.footnote).foregroundStyle(.secondary)
                    }
                } header: {
                    Text("자동 탐색")
                } footer: {
                    Text("Bonjour의 표준 PTP 및 SSH 서비스를 검색합니다. Sony 카메라의 실제 광고 방식은 장비에서 확인할 예정입니다.")
                }
                Section {
                    TextField("카메라 IP 주소", text: $address)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .keyboardType(.asciiCapable)
                    TextField("SSH 포트", text: $port).keyboardType(.numberPad)
                    Button("IP 주소로 인증 시도") {
                        discovery.stop()
                        selected = WirelessCandidate.manual(address: address, port: port)
                    }.disabled(WirelessCandidate.manual(address: address, port: port) == nil)
                } header: {
                    Text("직접 연결")
                } footer: {
                    Text("검색되지 않으면 카메라에 표시된 IP를 입력하세요. 22는 표준 SSH 포트입니다. Sony 장비의 실제 포트는 확인이 필요합니다.")
                }
                Section("카메라 준비") {
                    Text("iPhone과 카메라를 같은 Wi-Fi에 연결하거나 카메라 Wi-Fi Direct에 연결하세요.")
                    Text("카메라에서 PC 원격 기능과 접근 인증을 켜고 접근 인증 정보를 확인하세요.")
                }.font(.subheadline)
            }
            .navigationTitle("무선 카메라 탐색")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("닫기") { dismiss() } }
            }
            .onAppear { if selected == nil && discovery.candidates.isEmpty { discovery.start() } }
            .onDisappear { discovery.stop() }
            .sheet(item: $selected) { candidate in
                WirelessAuthenticationView(candidate: candidate)
            }
        }
    }

    private func candidateRow(_ candidate: WirelessCandidate, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(candidate.name).foregroundStyle(.primary)
            Text(detail).font(.caption).foregroundStyle(.secondary)
        }
    }
}

private struct WirelessAuthenticationView: View {
    @Environment(\.dismiss) private var dismiss
    let candidate: WirelessCandidate
    @State private var username = ""
    @State private var password = ""
    @State private var fingerprint = ""
    @State private var authenticating = false
    @State private var message: String?
    @State private var success = false

    var body: some View {
        NavigationStack {
            Form {
                Section("대상 기기") {
                    Text(candidate.name)
                    LabeledContent("카메라 기종", value: "미확인")
                }
                Section {
                    TextField("사용자 이름", text: $username)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField("카메라 비밀번호", text: $password)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField("카메라 SHA-256 지문", text: $fingerprint)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button {
                        guard let pin = HostFingerprint(fingerprint) else { return }
                        let user = username
                        let secret = password
                        username = ""
                        password = ""
                        fingerprint = ""
                        authenticating = true
                        message = nil
                        success = false
                        Task { await authenticate(user: user, secret: secret, pin: pin) }
                    } label: {
                        if authenticating {
                            ProgressView("암호화 SSH 인증 중…")
                        } else {
                            Text("지문 검증 및 인증")
                        }
                    }
                    .disabled(authenticating || username.isEmpty || password.isEmpty || HostFingerprint(fingerprint) == nil)
                } header: {
                    Text("접근 인증 정보")
                } footer: {
                    Text("카메라의 접근 인증 정보 화면에 표시된 값을 입력하세요. SHA-256 지문이 일치할 때만 비밀번호를 전송하며 입력값은 저장하지 않습니다.")
                }
                .disabled(authenticating)
                if let message {
                    Section("인증 결과") {
                        Label(message, systemImage: success ? "checkmark.shield.fill" : "exclamationmark.triangle")
                            .foregroundStyle(success ? .green : .secondary)
                    }
                }
            }
            .navigationTitle("접근 인증")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }.disabled(authenticating)
                }
            }
            .interactiveDismissDisabled(authenticating)
        }
    }

    private func authenticate(user: String, secret: String, pin: HostFingerprint) async {
        defer { authenticating = false }
        do {
            try await SSHAuthenticator().authenticate(endpoint: candidate.endpoint, username: user, password: secret, fingerprint: pin)
            success = true
            message = "SSH 접근 인증 성공. 인증 확인 후 연결을 종료했습니다. 기종 조회 및 촬영 제어는 아직 확인되지 않았습니다."
        } catch {
            message = (error as? SSHAuthenticationError)?.errorDescription ?? SSHAuthenticationError.transport.errorDescription
        }
    }
}
