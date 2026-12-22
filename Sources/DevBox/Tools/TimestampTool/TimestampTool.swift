import Combine
import SwiftUI

struct TimestampTool: DevTool {
    let id = "timestamp"
    let name = "Unix 时间戳"
    let subtitle = "支持秒 / 毫秒时间戳与标准日期双向解析，自动识别输入格式"
    let icon = "clock"
    let shortcutDigit = 1
    let keywords = ["unix", "timestamp", "time", "date", "时间戳", "日期", "转换"]

    func matchPriority(for clipboardText: String) -> Int {
        let trimmed = clipboardText.trimmingCharacters(in: .whitespacesAndNewlines)
        if (trimmed.count == 10 || trimmed.count == 13), trimmed.allSatisfy(\.isNumber) {
            return 90
        }
        if TimestampConverter.parse(input: trimmed, preferredUnit: .seconds, timeZone: .current) != nil {
            if trimmed.contains("-") || trimmed.contains("/") || trimmed.contains("年") || trimmed.contains("T") {
                return 75
            }
        }
        return 0
    }

    @MainActor
    func makeView(context: ToolContext) -> AnyView {
        AnyView(TimestampToolView(appState: context.appState))
    }
}

private struct TimestampToolView: View {
    @ObservedObject var appState: AppState

    @State private var inputText: String = TimestampConverter.buildResult(
        for: Date(),
        timeZone: TimezoneOption.presets[0].timeZone
    ).formattedLocal
    @State private var selectedUnit: TimestampUnit = .seconds
    @State private var selectedTimezoneId: String = "Asia/Shanghai"
    @State private var autoTick: Bool = true
    @State private var liveTimestamp: Int64 = Int64(Date().timeIntervalSince1970)

    private let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    private var selectedTimezone: TimezoneOption {
        TimezoneOption.presets.first { $0.id == selectedTimezoneId } ?? TimezoneOption.presets[0]
    }

    private var conversionResult: TimestampConversionResult? {
        TimestampConverter.parse(
            input: inputText,
            preferredUnit: selectedUnit,
            timeZone: selectedTimezone.timeZone
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Tool Title Header
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Unix 时间戳互转")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(DevBoxTheme.textPrimary)
                    Text("支持秒 / 毫秒时间戳及「2026-12-22 11」等日期字符串双向解析")
                        .font(.system(size: 13))
                        .foregroundColor(DevBoxTheme.textLabel)
                }

                Spacer()

                HStack(spacing: 8) {
                    Button {
                        inputText = ""
                        appState.lastOutputText = ""
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "trash")
                                .font(.system(size: 12, weight: .medium))
                            Text("清空")
                                .font(.system(size: 13, weight: .medium))
                        }
                        .foregroundColor(DevBoxTheme.textSecondary)
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(DevBoxTheme.secondaryButtonBackground)
                        )
                    }
                    .buttonStyle(.plain)

                    Button {
                        let now = Date()
                        liveTimestamp = Int64(now.timeIntervalSince1970)
                        inputText = TimestampConverter.buildResult(for: now, timeZone: selectedTimezone.timeZone).formattedLocal
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "clock")
                                .font(.system(size: 12, weight: .semibold))
                            Text("获取当前时间")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(DevBoxTheme.accent)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Live Unix Clock Bar
            HStack {
                HStack(spacing: 10) {
                    Circle()
                        .fill(autoTick ? DevBoxTheme.statusGreen : DevBoxTheme.textHint)
                        .frame(width: 8, height: 8)
                    Text("实时时间戳")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(DevBoxTheme.textLabel)
                    Text(verbatim: String(liveTimestamp))
                        .font(.system(size: 18, weight: .bold, design: .monospaced))
                        .foregroundColor(DevBoxTheme.textPrimary)
                        .textSelection(.enabled)
                }

                Spacer()

                HStack(spacing: 12) {
                    CopyButton(text: "\(liveTimestamp)", title: "复制", compact: false)

                    HStack(spacing: 8) {
                        Text("自动走时")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(DevBoxTheme.textMuted)
                        Toggle("", isOn: $autoTick)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .controlSize(.small)
                    }
                }
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(DevBoxTheme.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(DevBoxTheme.borderSubtle, lineWidth: 1)
            )

            // Input & Options Row
            HStack(spacing: 12) {
                TextField("输入 Unix 时间戳或日期（如 2026-12-22 11、2026年12月22日 11时）…", text: $inputText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13.5, design: .monospaced))
                    .foregroundColor(DevBoxTheme.textPrimary)
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(DevBoxTheme.inputBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(DevBoxTheme.accent, lineWidth: 1)
                    )

                Picker("", selection: $selectedUnit) {
                    ForEach(TimestampUnit.allCases) { unit in
                        Text(unit.label).tag(unit)
                    }
                }
                .labelsHidden()
                .frame(width: 124, height: 40)

                Picker("", selection: $selectedTimezoneId) {
                    ForEach(TimezoneOption.presets) { tz in
                        Text(tz.label).tag(tz.id)
                    }
                }
                .labelsHidden()
                .frame(width: 148, height: 40)
            }

            // Conversion Results Panel
            if let result = conversionResult {
                VStack(spacing: 0) {
                    ResultRow(
                        label: "秒时间戳 (s)",
                        value: "\(result.seconds)",
                        showDivider: true
                    )
                    ResultRow(
                        label: "毫秒时间戳 (ms)",
                        value: "\(result.milliseconds)",
                        showDivider: true
                    )
                    ResultRow(
                        label: "本地时间 (\(selectedTimezone.label))",
                        value: result.formattedLocal,
                        showDivider: true
                    )
                    ResultRow(
                        label: "ISO 8601 标准",
                        value: result.iso8601,
                        showDivider: true
                    )
                    ResultRow(
                        label: "相对时间与日历",
                        value: result.relativeSummary,
                        valueColor: DevBoxTheme.accent,
                        showDivider: false
                    )
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 16)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(DevBoxTheme.cardBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(DevBoxTheme.borderSubtle, lineWidth: 1)
                )
            } else if !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(DevBoxTheme.errorText)
                    Text("无法识别的时间格式。支持 10/13 位时间戳、ISO 8601，或 2026-12-22 11 / 2026年12月22日 11时 等日期字符串。")
                        .font(.system(size: 12.5))
                        .foregroundColor(DevBoxTheme.errorText)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(DevBoxTheme.errorBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(DevBoxTheme.errorBorder, lineWidth: 1)
                )
            }

            Spacer(minLength: 0)
        }
        .onReceive(timer) { _ in
            if autoTick {
                liveTimestamp = Int64(Date().timeIntervalSince1970)
            }
        }
        .onAppear {
            consumePendingIfNeeded()
            syncLastOutput()
        }
        .onChange(of: appState.pendingInputByTool["timestamp"]) { _, _ in
            consumePendingIfNeeded()
        }
        .onChange(of: inputText) { _, _ in
            syncLastOutput()
        }
        .onChange(of: selectedUnit) { _, _ in
            syncLastOutput()
        }
        .onChange(of: selectedTimezoneId) { _, _ in
            syncLastOutput()
        }
    }

    private func consumePendingIfNeeded() {
        if let pending = appState.consumePendingInput(for: "timestamp") {
            inputText = pending
        }
    }

    private func syncLastOutput() {
        guard let result = conversionResult else {
            appState.lastOutputText = ""
            return
        }
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.allSatisfy(\.isNumber) {
            appState.lastOutputText = result.formattedLocal
        } else {
            appState.lastOutputText = selectedUnit == .milliseconds ? "\(result.milliseconds)" : "\(result.seconds)"
        }
    }
}

private struct ResultRow: View {
    let label: String
    let value: String
    var valueColor: Color = DevBoxTheme.textPrimary
    let showDivider: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(label)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(DevBoxTheme.textLabel)

                Spacer()

                HStack(spacing: 12) {
                    Text(verbatim: value)
                        .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(valueColor)
                        .textSelection(.enabled)

                    CopyButton(text: value, title: nil, compact: true)
                }
            }
            .frame(height: 44)

            if showDivider {
                Rectangle()
                    .fill(DevBoxTheme.borderSubtle)
                    .frame(height: 1)
            }
        }
    }
}
