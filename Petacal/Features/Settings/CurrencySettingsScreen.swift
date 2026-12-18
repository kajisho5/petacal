import PetaCore
import SwiftUI

/// 設定 > 表示 > 通貨. Amounts are kept as typed: changing the currency does not convert them, so the
/// change is confirmed first (design/design-spec.md D.2).
struct CurrencySettingsScreen: View {
    @AppStorage(Amount.currencyKey) private var chosen = Money.defaultCurrency(for: .current)
    @State private var pending: String?

    /// The region's currency first, then common ones.
    private var codes: [String] {
        let common = ["JPY", "USD", "EUR", "GBP", "CAD", "AUD", "NZD", "CHF", "SEK", "NOK", "DKK", "KRW", "TWD",
                      "HKD", "SGD", "CNY", "THB", "MYR", "IDR", "PHP", "VND", "INR", "BRL", "MXN"]
        var out = [Money.defaultCurrency(for: .current)]
        if !out.contains(chosen) { out.append(chosen) }
        out += common.filter { !out.contains($0) }
        return out
    }

    var body: some View {
        List {
            Section {
                ForEach(codes, id: \.self) { code in
                    Button {
                        if code != chosen { pending = code }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: Locale.current.localizedString(forCurrencyCode: code) ?? code)
                                Text(verbatim: "\(code) · \(Money.text(123456 * pow10(Money.minorUnits(code)) / 100, currency: code, locale: .current))")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if code == chosen {
                                Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                                    .accessibilityLabel(Text("選択中"))
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } footer: {
                Text("金額は入れた数字のまま残ります。通貨を変えても、今までの金額は換算されません。")
            }
        }
        .navigationTitle("通貨")
        .inlineTitle()
        .alert("通貨を変えますか？", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })) {
            Button("変える") {
                if let pending { chosen = pending }
                pending = nil
            }
            Button("キャンセル", role: .cancel) { pending = nil }
        } message: {
            Text("今までの金額は換算されず、数字はそのままで新しい通貨として表示されます。")
        }
    }

    private func pow10(_ n: Int) -> Int { (0..<n).reduce(1) { value, _ in value * 10 } }
}
