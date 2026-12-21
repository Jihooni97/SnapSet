import Foundation

// Local presentation values only. These are not Sony property codes.
enum Setting: String, Codable, CaseIterable, Identifiable {
    case mode = "촬영 모드"
    case aperture = "조리개"
    case shutter = "셔터 속도"
    case iso = "ISO"
    case focus = "초점 모드"
    case area = "초점 영역"
    case white = "화이트 밸런스"
    case drive = "드라이브 모드"
    case steady = "손떨림 보정"

    var id: Self { self }
    var choices: [String] {
        switch self {
        case .mode: ["A", "M", "S", "P"]
        case .aperture:
            [
                "F2.8", "F3.2", "F3.5", "F4", "F4.5", "F5", "F5.6", "F6.3", "F7.1", "F8", "F9", "F10", "F11",
                "F13", "F16", "F22",
            ]
        case .shutter:
            [
                "1/4000", "1/2000", "1/1000", "1/500", "1/320", "1/250", "1/160", "1/125", "1/100", "1/80", "1/60",
                "1/30", "1/15", "1/8", "1/4", "1/2", "1s", "2s", "4s", "8s", "10s", "15s", "20s", "30s",
            ]
        case .iso:
            [
                "AUTO", "100", "125", "160", "200", "250", "320", "400", "500", "640", "800", "1000", "1250",
                "1600", "2000", "2500", "3200", "4000", "5000", "6400", "12800", "25600",
            ]
        case .focus: ["AF-S", "AF-C", "MF"]
        case .area: ["와이드", "존", "스팟 M", "추적: 존"]
        case .white: ["자동", "태양광", "그늘", "흐림", "백열등"]
        case .drive: ["단일 촬영", "연속 촬영", "셀프타이머 2초"]
        case .steady: ["켬", "끔"]
        }
    }
}

typealias Settings = [Setting: String]

extension Dictionary where Key == Setting, Value == String {
    func issue(current: Settings = [:]) -> String? {
        if isEmpty { return "적용할 항목을 하나 이상 선택하세요." }
        for key in Setting.allCases {
            if let value = self[key], !key.choices.contains(value) {
                return "\(key.rawValue) 값을 다시 선택하세요."
            }
        }
        if let mode = self[.mode] ?? current[.mode] {
            if self[.aperture] != nil && !["A", "M"].contains(mode) {
                return "조리개를 지정하려면 A 또는 M 모드를 선택하세요."
            }
            if self[.shutter] != nil && !["S", "M"].contains(mode) {
                return "셔터 속도를 지정하려면 S 또는 M 모드를 선택하세요."
            }
        }
        if let area = self[.area], let focus = self[.focus] ?? current[.focus] {
            if focus == "MF" { return "수동 초점에서는 초점 영역을 제외하세요." }
            if area == "추적: 존" && focus != "AF-C" { return "추적 영역에는 AF-C가 필요합니다." }
        }
        return nil
    }

    var summary: String {
        Setting.allCases.compactMap { key in
            self[key].map { key == .iso ? "ISO " + $0 : $0 }
        }.prefix(3).joined(separator: "   ·   ")
    }
}

enum Category: String, CaseIterable, Codable {
    case landscape = "풍경"
    case portrait = "인물"
    case night = "야간"
    case daily = "일상"
    case action = "동작"
}

struct Preset: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var name = ""
    var category = Category.daily
    var scene = 14
    var purpose = ""
    var environment = ""
    var focal = "16–35mm"
    var tripod = false
    var filter = ""
    var values: Settings = [:]
    var isDefault: Bool { id.hasPrefix("scene-") }

    func copyForEditing() -> Self {
        var copy = self
        copy.id = UUID().uuidString
        copy.name += " 사본"
        return copy
    }

    static let defaults: [Preset] = {
        func scene(
            _ index: Int, _ title: String, _ category: Category, _ purpose: String,
            _ environment: String, _ focal: String, _ filter: String, _ settings: Settings,
            tripod: Bool = false
        ) -> Preset {
            Preset(
                id: "scene-\(index)", name: title, category: category, scene: index,
                purpose: purpose, environment: environment, focal: focal + "mm",
                tripod: tripod, filter: filter, values: settings)
        }
        let lowLight = "빛 손실을 줄이려면 CPL을 빼세요."
        let skin = "얼굴에 빛이 부족하면 CPL을 빼세요."
        return [
            scene(
                0, "주간 풍경", .landscape, "가까운 나무부터 먼 산까지 또렷하게 담아요.",
                "맑은 날의 산과 호수", "16–24", "물 반사를 보며 천천히 돌리세요. 16mm에서는 하늘이 얼룩져 보일 수 있어요.",
                [.mode: "A", .aperture: "F8", .iso: "100", .focus: "AF-S", .area: "스팟 M", .white: "태양광"]),
            scene(
                1, "주간 스냅", .daily, "지나가는 사람과 거리의 표정을 포착해요.",
                "낮의 골목과 여행지", "24–35", "유리창 반사가 거슬릴 때만 사용하세요.",
                [.mode: "M", .aperture: "F5.6", .shutter: "1/500", .iso: "AUTO", .focus: "AF-C", .area: "와이드"]),
            scene(
                2, "인물 사진", .portrait, "인물의 눈에 초점을 맞추고 배경을 부드럽게 흐려요.",
                "부드러운 그늘이나 창가", "35", skin,
                [.mode: "A", .aperture: "F2.8", .iso: "AUTO", .focus: "AF-C", .area: "와이드"]),
            scene(
                3, "야간 거리", .night, "간판의 색과 빗길에 번진 불빛을 함께 담아요.",
                "네온사인과 가로등이 있는 골목", "20–35", "바닥에 비친 빛을 살리려면 CPL을 빼세요.",
                [.mode: "M", .aperture: "F2.8", .shutter: "1/125", .iso: "AUTO", .focus: "AF-C", .steady: "켬"]),
            scene(
                4, "커플 사진", .portrait, "두 사람이 비슷한 거리에 서면 얼굴을 함께 선명하게 담기 좋아요.",
                "공원이나 해 질 무렵의 해변", "28–35", skin,
                [.mode: "A", .aperture: "F4", .iso: "AUTO", .focus: "AF-C", .area: "존"]),
            scene(
                5, "야간 인물", .night, "가로등 옆에 인물을 두고 배경에 빛망울을 만들어요.",
                "조명이 있는 저녁 거리", "35", lowLight,
                [.mode: "M", .aperture: "F2.8", .shutter: "1/160", .iso: "AUTO", .focus: "AF-C", .steady: "켬"]),
            scene(
                6, "야경 장노출", .night, "고정된 도시 풍경 사이로 자동차의 빛이 흐르게 해요.",
                "차량이 지나는 도로가 내려다보이는 안전한 장소", "16–24", lowLight,
                [
                    .mode: "M", .aperture: "F8", .shutter: "8s", .iso: "100", .focus: "AF-S", .steady: "끔",
                    .drive: "셀프타이머 2초",
                ], tripod: true),
            scene(
                7, "별 사진", .night, "별을 확대해 직접 초점을 맞추고 궤적이 생기면 노출 시간을 줄여요.",
                "달빛과 도시 불빛이 적은 맑은 밤", "16", lowLight,
                [
                    .mode: "M", .aperture: "F2.8", .shutter: "10s", .iso: "3200", .focus: "MF", .steady: "끔",
                    .drive: "셀프타이머 2초",
                ], tripod: true),
            scene(
                8, "일출 및 일몰", .landscape, "하늘의 밝은 부분이 하얗게 날아가지 않도록 노출을 확인해요.",
                "수평선이 트인 해안과 능선", "16–35", "하늘의 색이 고르지 않으면 CPL을 빼세요.",
                [.mode: "A", .aperture: "F8", .iso: "100", .white: "태양광", .focus: "AF-S"], tripod: true),
            scene(
                9, "카페 및 실내", .daily, "창문으로 들어오는 빛과 실내의 온기를 남겨요.",
                "자연광과 실내 조명이 섞인 공간", "20–28", lowLight,
                [.mode: "A", .aperture: "F2.8", .iso: "AUTO", .white: "자동", .steady: "켬"]),
            scene(
                10, "음식 사진", .daily, "접시의 가장자리까지 보이도록 한 걸음 물러서서 찍어요.",
                "창가 옆 테이블", "35", "접시의 반사만 조금 줄이고 음식의 윤기는 남기세요.",
                [.mode: "A", .aperture: "F4", .iso: "AUTO", .focus: "AF-S", .area: "스팟 M"]),
            scene(
                11, "반려동물", .action, "눈높이를 낮춰 달려오는 순간의 표정을 잡아요.",
                "한낮의 넓은 잔디밭", "28–35", "셔터 속도 확보를 위해 CPL을 빼세요.",
                [
                    .mode: "M", .aperture: "F4", .shutter: "1/1000", .iso: "AUTO", .focus: "AF-C", .area: "추적: 존",
                    .drive: "연속 촬영",
                ]),
            scene(
                12, "움직이는 피사체", .action, "피사체를 따라가며 빠른 움직임을 정지시켜요.",
                "밝은 야외 스포츠 현장", "24–35", "감도가 너무 높으면 CPL을 빼세요.",
                [.mode: "S", .shutter: "1/2000", .iso: "AUTO", .focus: "AF-C", .area: "추적: 존", .drive: "연속 촬영"]),
            scene(
                13, "역광 인물", .portrait, "머리카락 가장자리에 빛이 걸리도록 각도를 조절해요.",
                "해가 낮은 아침이나 저녁", "35", skin,
                [.mode: "A", .aperture: "F2.8", .iso: "AUTO", .focus: "AF-C", .area: "존"]),
        ]
    }()
}
