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

    private var panelTextColor: Color {
        colorScheme == .dark
            ? Color(red: 0.74, green: 0.89, blue: 0.83)
            : Color(red: 0.18, green: 0.34, blue: 0.28)
    }

    var body: some View {
        Group {
            if let content = entry.content, let schedule = content.schedule {
                if family == .systemMedium {
                    medium(content, schedule: schedule)
                } else {
                    small(schedule: schedule)
                }
            } else {
                status
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay {
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(.primary.opacity(0.38), style: StrokeStyle(lineWidth: 0.75, dash: [5, 4]))
                .padding(4)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    // MARK: - 小サイズ

    private func small(schedule: ScheduleDisplayItem) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            smallHeader
                .padding(.horizontal, 12)
                .padding(.bottom, 4)

            Divider()
                .padding(.horizontal, 12)

            // 狭い表示領域でも開始時刻の1行分の高さを先に確保する。
            Text(scheduleTime(schedule.startDate) + "〜")
                .font(timeFont)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 2)

            Text(schedule.title)
                .font(.custom("RoundedMplus1c-Medium", size: 20, relativeTo: .title3))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .padding(.horizontal, 7)
                .background(accentBackground)

            VStack(alignment: .leading, spacing: 3) {
                placeDetail(schedule.place)
                detail(schedule.memo, icon: "note.text")
            }
            .padding(.horizontal, 24)
            .padding(.top, 4)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 11)
    }

    private var smallHeader: some View {
        HStack(alignment: .top, spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                Text(dateLabel)
                    .font(headerFont)
                if let city = entry.weather?.city, !city.isEmpty {
                    Text(city)
                        .font(.custom("RoundedMplus1c-Regular", size: 9, relativeTo: .caption2))
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity, alignment: .leading)

            if let weather = entry.weather {
                Image(systemName: weather.symbolName)
                    .font(.system(size: 30))
                    .frame(width: 40, height: 42, alignment: .bottom)
                    .padding(.trailing, 5)
                    .accessibilityLabel("天気")
            }
        }
        .frame(minHeight: 42, alignment: .topLeading)
    }

    // MARK: - 中サイズ

    private func medium(_ content: WidgetScheduleContent, schedule: ScheduleDisplayItem) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                header
                Text(content.todayCount > 0 ? "今日は充実した1日" : "今日の予定はありません")
                    .font(titleFont)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.leading, 20)
            }
            .padding(.horizontal, 14)
            .padding(.top, 11)
            .padding(.bottom, 13)
            .frame(minHeight: 69, alignment: .topLeading)

            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    sectionLabel(content.isOngoing ? "進行中の予定" : "次の予定")
                    HStack(alignment: .top, spacing: 8) {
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
                    VStack(alignment: .leading, spacing: 3) {
                        sectionLabel(action.isDeparture ? "移動予定" : "行動ヒント")
                        Text(time(action.date) + " " + (action.isDeparture ? "出発" : action.label))
                            .font(timeFont)
                            .foregroundStyle(panelTextColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .padding(.leading, 8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else if !schedule.memo.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        sectionLabel("メモ")
                        detail(schedule.memo, icon: "note.text")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .frame(maxHeight: .infinity, alignment: .topLeading)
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
            Text(dateLabel)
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

    private var dateLabel: String {
        let locale = Locale(identifier: "ja_JP")
        let day = entry.date.formatted(.dateTime.month().day().locale(locale))
        let weekday = entry.date.formatted(.dateTime.weekday(.abbreviated).locale(locale))
        return day + "（" + weekday + "）"
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.custom("RoundedMplus1c-Regular", size: 9, relativeTo: .caption2))
            .foregroundStyle(panelTextColor)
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
