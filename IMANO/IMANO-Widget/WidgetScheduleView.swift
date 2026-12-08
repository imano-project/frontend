import SwiftUI
import WidgetKit

/// ウィジェットのサイズとデータの有無に応じて表示を切り替える。
struct WidgetScheduleView: View {
    @Environment(\.colorScheme) private var colorScheme

    let entry: WidgetScheduleEntry
    let family: WidgetFamily

    private let captionFont = Font.custom("RoundedMplus1c-Regular", size: 11, relativeTo: .caption2)
    private let headerFont = Font.custom("RoundedMplus1c-Medium", size: 12, relativeTo: .caption)
    private let timeFont = Font.custom("RoundedMplus1c-Medium", size: 12, relativeTo: .caption)
        .monospacedDigit()
    private let titleFont = Font.custom("RoundedMplus1c-Medium", size: 17, relativeTo: .headline)

    private var accentBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.10, green: 0.28, blue: 0.23)
            : Color(red: 0.76, green: 0.94, blue: 0.87)
    }

    var body: some View {
        Group {
            if let content = entry.content, let schedule = content.schedule {
                if family == .systemMedium {
                    medium(content, schedule: schedule)
                } else {
                    small(content, schedule: schedule)
                }
            } else {
                status
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - 小サイズ

    private func small(_ content: WidgetScheduleContent, schedule: ScheduleDisplayItem) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            header
                .padding(.horizontal, 11)
            Text("今日の予定 \(content.todayCount)件")
                .font(captionFont)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
            Spacer(minLength: 0)
            Divider().padding(.horizontal, 8)
            // 狭い表示領域でも開始時刻の1行分の高さを先に確保する。
            Text(scheduleTime(schedule.startDate) + "〜")
                .font(timeFont)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 11)
            Text(schedule.title)
                .font(.custom("RoundedMplus1c-Medium", size: 20, relativeTo: .title3))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .padding(.horizontal, 7)
                .background(accentBackground)
            VStack(alignment: .leading, spacing: 3) {
                placeDetail(schedule.place)
                if let action = content.action {
                    detail(time(action.date) + " " + action.label, icon: "clock")
                } else {
                    detail(schedule.memo, icon: "note.text")
                }
            }
            .padding(.horizontal, 11)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
    }

    // MARK: - 中サイズ

    private func medium(_ content: WidgetScheduleContent, schedule: ScheduleDisplayItem) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                header
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("今日の予定 \(content.todayCount)件")
                        .font(titleFont)
                        .layoutPriority(1)
                    if !content.todayTitles.isEmpty {
                        Text(content.todayTitles.joined(separator: "・"))
                            .font(captionFont)
                            .foregroundStyle(.secondary)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 10)
            VStack {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        sectionLabel(content.isOngoing ? "進行中の予定" : "次の予定")
                        HStack(alignment: .top, spacing: 5) {
                            Text(scheduleTime(schedule.startDate))
                                .font(timeFont)
                                .layoutPriority(1)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(schedule.title)
                                    .font(titleFont)
                                placeDetail(schedule.place)
                            }
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if let action = content.action {
                        VStack(alignment: .leading, spacing: 4) {
                            sectionLabel("行動ヒント")
                            HStack{
                                Text(time(action.date))
                                    .font(timeFont)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                Text(action.label)
                                    .font(timeFont)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    } else if !schedule.memo.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            sectionLabel("メモ")
                            detail(schedule.memo, icon: "note.text")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 8)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(accentBackground)
        }
    }

    // MARK: - 予定なし・読み込み失敗

    private var status: some View {
        VStack(alignment: .leading, spacing: 6) {
            header
            Spacer(minLength: 2)
            if let content = entry.content {
                Text(content.todayCount == 0 ? "今日の予定はありません" : "今日の残りの予定はありません")
                    .font(titleFont)
                Text(content.todayCount == 0 ? "IMANO で予定を追加できます" : "IMANO で今日の予定を確認できます")
                    .font(captionFont)
                    .foregroundStyle(.secondary)
            } else {
                Text("予定を読み込めません")
                    .font(titleFont)
                Text("IMANO を開いて予定を確認してください")
                    .font(captionFont)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 2)
        }
        .lineLimit(2)
        .minimumScaleFactor(0.75)
        .padding(12)
    }

    // MARK: - 共通の表示部品

    private var header: some View {
        HStack(spacing: 4) {
            Text(entry.date.formatted(
                .dateTime.month().day().weekday(.abbreviated).locale(Locale(identifier: "ja_JP"))
            ))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            Spacer(minLength: 2)
            if let weather = entry.weather, weather.temperature.isFinite {
                HStack(spacing: 3) {
                    Image(systemName: weather.symbolName)
                        .accessibilityHidden(true)
                    if family == .systemMedium {
                        Text(weather.temperature.formatted(.number.precision(.fractionLength(0))) + "℃")
                    }
                }
                .accessibilityLabel("気温 " + weather.temperature.formatted(.number.precision(.fractionLength(0))) + "度")
            }
        }
        .font(headerFont)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(captionFont)
            .foregroundStyle(.secondary)
    }

    private func placeDetail(_ place: String) -> some View {
        detail(place) {
            // ピンにラベルの前景色を適用し、ライト・ダーク両方で見えるようにする。
            Image("MapPin")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 12, height: 12)
        }
    }

    private func detail(_ text: String, icon: String) -> some View {
        detail(text) { Image(systemName: icon) }
    }

    @ViewBuilder
    private func detail<Icon: View>(_ text: String, @ViewBuilder icon: () -> Icon) -> some View {
        if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            HStack(spacing: 3) {
                icon()
                    .accessibilityHidden(true)
                Text(text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .font(captionFont)
        }
    }

    // 翌日以降の予定は日付も表示して、今日の予定と区別する。
    private func scheduleTime(_ date: Date) -> String {
        if Calendar.current.isDate(date, inSameDayAs: entry.date) {
            return time(date)
        }
        return date.formatted(.dateTime.month().day().hour().minute().locale(Locale(identifier: "ja_JP")))
    }

    private func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute().locale(Locale(identifier: "ja_JP")))
    }
}
