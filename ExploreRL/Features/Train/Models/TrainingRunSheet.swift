enum TrainingRunSheet: String, Identifiable {
    case evaluation, info, save, load

    var id: Self { self }
}
