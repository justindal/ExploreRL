import Foundation

enum HyperparameterValue: Equatable {
    case number(Double)
    case float(Float)
    case whole(Int)
    case flag(Bool)
    case text(String)
}

extension HyperparameterAccessor {
    func value(for definition: HyperparameterDefinition) -> HyperparameterValue {
        switch definition.type {
        case .double: .number(doubleValue(for: definition.id))
        case .float: .float(floatValue(for: definition.id))
        case .int: .whole(intValue(for: definition.id))
        case .bool: .flag(boolValue(for: definition.id))
        case .string: .text(stringValue(for: definition.id))
        }
    }

    static func set(_ value: HyperparameterValue, id: String, on config: inout TrainingConfig) {
        switch value {
        case .number(let value): setDouble(id: id, value: value, on: &config)
        case .float(let value): setFloat(id: id, value: value, on: &config)
        case .whole(let value): setInt(id: id, value: value, on: &config)
        case .flag(let value): setBool(id: id, value: value, on: &config)
        case .text(let value): setString(id: id, value: value, on: &config)
        }
    }
}
