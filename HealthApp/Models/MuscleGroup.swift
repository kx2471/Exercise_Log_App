import Foundation

enum MuscleGroup: String, CaseIterable, Codable, Identifiable {
    case chest = "가슴"
    case back = "등"
    case shoulder = "어깨"
    case biceps = "이두"
    case triceps = "삼두"
    case legs = "하체"
    case abs = "복근"
    case forearms = "전완"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .chest: return "figure.arms.open"
        case .back: return "figure.rower"
        case .shoulder: return "figure.boxing"
        case .biceps: return "figure.strengthtraining.traditional"
        case .triceps: return "figure.strengthtraining.functional"
        case .legs: return "figure.run"
        case .abs: return "figure.core.training"
        case .forearms: return "hand.raised.fill"
        }
    }

    var exercises: [String] {
        switch self {
        case .chest:
            return ["벤치프레스", "인클라인 벤치프레스", "디클라인 벤치프레스", "덤벨 플라이", "케이블 크로스오버", "푸쉬업", "체스트 프레스 머신", "펙덱 플라이"]
        case .back:
            return ["데드리프트", "바벨 로우", "랫풀다운", "시티드 로우", "풀업", "원암 덤벨 로우", "티바 로우", "백 익스텐션"]
        case .shoulder:
            return ["오버헤드 프레스", "사이드 레터럴 레이즈", "프론트 레이즈", "리어 델트 플라이", "덤벨 숄더 프레스", "업라이트 로우", "페이스 풀", "아놀드 프레스"]
        case .biceps:
            return ["바벨 컬", "덤벨 컬", "해머 컬", "프리처 컬", "인클라인 덤벨 컬", "컨센트레이션 컬", "케이블 컬", "이지바 컬"]
        case .triceps:
            return ["트라이셉스 푸쉬다운", "오버헤드 트라이셉스 익스텐션", "딥스", "클로즈그립 벤치프레스", "스컬크러셔", "킥백", "다이아몬드 푸쉬업", "케이블 오버헤드 익스텐션"]
        case .legs:
            return ["스쿼트", "레그프레스", "레그 익스텐션", "레그 컬", "런지", "불가리안 스플릿 스쿼트", "카프 레이즈", "힙 쓰러스트"]
        case .abs:
            return ["크런치", "플랭크", "레그 레이즈", "러시안 트위스트", "바이시클 크런치", "행잉 레그 레이즈", "사이드 플랭크", "ab 롤아웃"]
        case .forearms:
            return ["리스트 컬", "리버스 리스트 컬", "파머스 워크", "리버스 컬", "그립 스퀴즈", "플레이트 핀치"]
        }
    }
}
