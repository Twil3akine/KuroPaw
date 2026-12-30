import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: Settings
    let quit: () -> Void

    private let labelWidth: CGFloat = 74
    private let rightToggleWidth: CGFloat = 108

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 0) {
                Text("目の色")
                Spacer()
                ForEach(Eyes.allCases, id: \.self) { eyes in
                    swatch(eyes.color, title: eyes.title, selected: settings.options.appearance.eyes == eyes) {
                        settings.options.appearance.eyes = eyes
                    }
                }
            }
            slider("大きさ", value: $settings.options.size, range: Options.sizes)
            HStack {
                Toggle("影を付ける", isOn: $settings.options.appearance.shading)
                Spacer()
                Toggle("白い縁取り", isOn: $settings.options.appearance.outline)
                    .frame(minWidth: rightToggleWidth, alignment: .leading)
            }
            .toggleStyle(.checkbox)
            .frame(height: 22)
            Divider().padding(.vertical, 2)
            HStack(spacing: 12) {
                Text("ポインタ").frame(width: labelWidth, alignment: .leading)
                Picker("ポインタ", selection: $settings.options.pointer) {
                    Text("標準").tag(PointerMark.standard)
                    Text("点").tag(PointerMark.dot)
                    Text("肉球").tag(PointerMark.paw)
                    Text("毛糸玉").tag(PointerMark.yarn)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
            }
            .help("「標準」で元のカーソルに戻ります。点・肉球・毛糸玉の中心がクリック位置です。")
            HStack(spacing: 0) {
                Text("ポインタの色").fixedSize()
                Spacer(minLength: 0)
                ForEach(PointerColor.allCases, id: \.self) { color in
                    swatch(color.color, title: "ポインタの色、" + color.title,
                           selected: settings.options.pointerColor == color) {
                        settings.options.pointerColor = color
                    }
                }
            }
            .disabled(settings.options.pointer == .standard)
            slider("猫との距離", value: $settings.options.gap, range: Options.distances)
                .help("左に動かすと猫がポインタに近づき、右に動かすと離れます。")
            Divider().padding(.vertical, 2)
            slider("効果音", value: $settings.options.volume, range: Options.volumes, isVolume: true)
                .help("チェックを外すと音量を覚えたまま消音します。音量を調整して指を離すと、鳴き声を試聴できます。")
            HStack {
                Text("お昼寝まで")
                Spacer()
                Picker("お昼寝まで", selection: $settings.options.napDelay) {
                    ForEach(Options.napDelays, id: \.self) { seconds in
                        Text(seconds == 0 ? "眠らない" : seconds == 60 ? "1分" : "\(seconds)秒").tag(seconds)
                    }
                }
                .labelsHidden()
                .frame(width: 100)
            }
            HStack {
                Toggle("スクショに写す", isOn: $settings.options.includeInScreenshots)
                    .help("猫とポインタが対象です。録画や画面共有では、オフでも映ることがあります。確実に隠すには一時停止してください。")
                Spacer()
                Toggle("動きを控えめに", isOn: $settings.options.quiet)
                    .help("歩いたり転がったりせずに、カーソルに付いていきます。")
                    .frame(minWidth: rightToggleWidth, alignment: .leading)
            }
            .toggleStyle(.checkbox)
            .frame(height: 22)
            Divider().padding(.vertical, 2)
            HStack {
                Button {
                    settings.paused.toggle()
                } label: {
                    Label(settings.paused ? "再開" : "一時停止", systemImage: settings.paused ? "play.fill" : "pause.fill")
                        .frame(width: 66, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .help("メニューバーの猫を右クリックしても切り替えられます。")
                Spacer()
                Button("初期設定に戻す") { settings.options = Options() }
                    .disabled(settings.options == Options())
                Spacer()
                Button("終了", action: quit)
                    .keyboardShortcut("q", modifiers: .command)
                    .frame(width: 66, alignment: .trailing)
            }
            .font(.callout)
            .buttonStyle(.plain)
            .frame(height: 22)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
        .frame(width: 336)
        .fixedSize()
    }

    private func slider(_ text: String, value: Binding<Double>, range: ClosedRange<Double>,
                        isVolume: Bool = false) -> some View {
        let amount = Int(value.wrappedValue)
        let label = isVolume ? (settings.options.soundEnabled ? "\(amount)%" : "消音") : "\(amount) pt"
        return HStack(spacing: 12) {
            if isVolume {
                Toggle(text, isOn: $settings.options.soundEnabled)
                    .toggleStyle(.checkbox)
                    .fixedSize()
                    .frame(width: labelWidth, alignment: .leading)
            } else {
                Text(text).frame(width: labelWidth, alignment: .leading)
            }
            Slider(value: Binding(get: { value.wrappedValue }, set: { value.wrappedValue = $0.rounded() }),
                   in: range, onEditingChanged: { editing in
                       if isVolume && !editing && settings.options.soundEnabled { settings.previewSound?() }
                   })
                .disabled(isVolume && settings.options.muted)
                .accessibilityLabel(isVolume ? "効果音の音量" : text)
                .accessibilityValue(isVolume ? label : "\(amount)ポイント")
            Text(label)
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 43, alignment: .trailing)
        }
        .frame(height: 22)
    }

    private func swatch(_ color: Int, title: String, selected: Bool,
                        action: @escaping () -> Void) -> some View {
        let dark = color == PointerColor.black.color
        return Button(action: action) {
            ZStack {
                Circle()
                    .fill(Color(cgColor: rgb(color)))
                    .overlay(Circle().stroke(dark ? .white.opacity(0.52) : .black.opacity(0.15), lineWidth: 1))
                    .frame(width: 18, height: 18)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(dark ? Color.white : Color.black)
                    Circle().stroke(.primary, lineWidth: 1.4).frame(width: 23, height: 23)
                }
            }
            .frame(width: 30, height: 26)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
