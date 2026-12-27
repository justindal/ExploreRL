/// Lets an agent that isn't in the Library yet be saved from its evaluation.
struct EvaluationSaving {
    let savedName: String?
    let suggestedName: () -> String
    let save: (String) throws -> Void
}
