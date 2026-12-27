import Foundation

struct Acknowledgement: Identifiable {
    let name: String
    let description: String
    let url: URL?

    var id: String { name }
}

extension Acknowledgement {
    static let packages: [Acknowledgement] = [
        Acknowledgement(
            name: "Gymnazo",
            description: "A reinforcement learning toolkit for Swift, inspired by Gymnasium.",
            url: URL(string: "https://github.com/justindal/Gymnazo")
        ),
        Acknowledgement(
            name: "MLX Swift",
            description: "High-performance machine learning framework for Apple Silicon by Apple.",
            url: URL(string: "https://github.com/ml-explore/mlx-swift")
        ),
        Acknowledgement(
            name: "Swift Collections",
            description: "Data structure implementations for Swift by Apple.",
            url: URL(string: "https://github.com/apple/swift-collections")
        ),
        Acknowledgement(
            name: "Box2D",
            description: "A 2D physics engine for games, used by Gymnazo environments.",
            url: URL(string: "https://box2d.org")
        ),
    ]

    static let references: [Acknowledgement] = [
        Acknowledgement(
            name: "Stable Baselines3",
            description: "A reliable reinforcement learning algorithms library in Python.",
            url: URL(string: "https://github.com/DLR-RM/stable-baselines3")
        ),
        Acknowledgement(
            name: "RL Baselines3 Zoo",
            description:
                "Training scripts, tuned hyperparameters, and benchmarks for Stable Baselines3.",
            url: URL(string: "https://github.com/DLR-RM/rl-baselines3-zoo")
        ),
    ]
}
