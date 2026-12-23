import SwiftUI

/// Caffeinate For's inline Hours and Minutes fields in root search.
@MainActor
enum KeepAwakeArgumentsAccessory {
    static func make(
        vm: PaletteState, metrics: InterfaceMetrics, focus: FocusState<String?>.Binding,
        onSubmit: @escaping () -> Void
    ) -> PaletteHeaderAccessory {
        let arguments = [
            InlineArgument(
                id: KeepAwakeDuration.hoursField, title: String(localized: "Hours"), isOptional: true),
            InlineArgument(
                id: KeepAwakeDuration.minutesField, title: String(localized: "Minutes"), isOptional: true)
        ]
        let owed = {
            KeepAwakeDuration.seconds(from: values(vm: vm)) == nil ? KeepAwakeDuration.hoursField : nil
        }
        return PaletteHeaderAccessory(
            width: InlineArgumentFields.totalWidth(for: arguments, hasIcon: true, metrics: metrics),
            fieldNames: arguments.map(\.id),
            firstIncompleteField: owed(),
            view: AnyView(
                InlineArgumentFields(
                    arguments: arguments, symbol: CommandID.caffeinateFor.sfSymbol,
                    tint: CommandID.caffeinateFor.tint,
                    value: { binding(for: $0, vm: vm) }, focused: focus,
                    openOptions: { _ in },
                    onSubmit: {
                        guard let owed = owed() else { return onSubmit() }
                        focus.wrappedValue = owed
                    }
                )
                .id(CommandID.caffeinateFor.rawValue))
        )
    }

    static func values(vm: PaletteState) -> [String: String] {
        [KeepAwakeDuration.hoursField, KeepAwakeDuration.minutesField].reduce(into: [:]) {
            let typed = binding(for: $1, vm: vm).wrappedValue
            if !typed.isEmpty { $0[$1] = typed }
        }
    }

    private static func binding(for field: String, vm: PaletteState) -> Binding<String> {
        let key = PaletteState.argumentKey(CommandID.caffeinateFor.rawValue, field)
        return Binding(get: { vm.commandArguments[key] ?? "" }, set: { vm.commandArguments[key] = $0 })
    }
}
