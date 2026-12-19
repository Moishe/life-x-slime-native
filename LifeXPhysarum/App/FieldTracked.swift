import Observation

/// A settings struct held so that each field is observed on its own.
///
/// A view bound to one field (a slider) is redrawn when that field changes, not
/// when any other does, which keeps a drag in the inspector from redrawing every
/// control in it. Fields are read and written as if on the struct itself
/// (`settings.palette`); `value` is the whole struct, for settings files. Writing
/// the whole value (a load, a reset) reaches every field's observers, and writing
/// a field reaches the whole value's observers. `didChange` is called after every
/// write, as a `didSet` would be.
@Observable @dynamicMemberLookup
final class FieldTracked<Value> {
    @ObservationIgnored private var storage: Value
    /// Counts whole-value writes. Field reads observe it, so controls bound to a
    /// field follow loads and resets as well as writes to the field.
    private var replacements = 0
    @ObservationIgnored var didChange: ((_ old: Value, _ new: Value) -> Void)?

    init(_ value: Value) {
        storage = value
    }

    var value: Value {
        get {
            access(keyPath: \.value)
            return storage
        }
        set {
            let old = storage
            withMutation(keyPath: \.value) { storage = newValue }
            replacements += 1
            didChange?(old, newValue)
        }
    }

    subscript<Field>(dynamicMember field: WritableKeyPath<Value, Field>) -> Field {
        get {
            access(keyPath: (\Self.value).appending(path: field))
            _ = replacements
            return storage[keyPath: field]
        }
        set {
            let old = storage
            withMutation(keyPath: \.value) {
                withMutation(keyPath: (\Self.value).appending(path: field)) { storage[keyPath: field] = newValue }
            }
            didChange?(old, storage)
        }
    }
}
