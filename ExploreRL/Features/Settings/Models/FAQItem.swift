import Foundation

struct FAQItem: Identifiable {
    let question: String
    let answer: String
    var hasAppFilesAction: Bool = false

    var id: String { question }
}

enum FAQTopic: CaseIterable, Identifiable {
    case start, agents, speed

    var id: Self { self }

    var title: String {
        switch self {
        case .start: "Getting started"
        case .agents: "Your agents"
        case .speed: "Speed"
        }
    }

    var items: [FAQItem] {
        switch self {
        case .start: FAQItem.start
        case .agents: FAQItem.agents
        case .speed: FAQItem.speed
        }
    }
}

extension FAQItem {
    fileprivate static let start: [FAQItem] = [
        FAQItem(
            question: "What is ExploreRL?",
            answer:
                "ExploreRL is an interactive app for learning and experimenting with reinforcement learning. Train agents across various environments and watch them improve in real time."
        ),
        FAQItem(
            question: "How do I train an agent?",
            answer:
                "Go to the Train tab, pick an environment, choose an algorithm, configure hyperparameters, and tap Start. You can watch the agent learn in real time and monitor metrics like reward and episode length."
        ),
        FAQItem(
            question: "Where can I learn how this works?",
            answer:
                "On iPhone, open Learn on the Home page. On iPad and Mac, open Explore. Both hold interactive, high-level overviews of reinforcement learning concepts and algorithms, and you can hide them in Settings."
        ),
        FAQItem(
            question: "What environments are available?",
            answer:
                "Classic control environments like CartPole, MountainCar, Acrobot, and Pendulum. Toy text environments like FrozenLake, Taxi, CliffWalking, and Blackjack. Box2D environments like LunarLander and CarRacing, including continuous variants. Arcade environments include Flappy Bird, Snake, 2048, Falling Blocks, Minesweeper, and Metro Run."
        ),
        FAQItem(
            question: "What algorithms are supported?",
            answer:
                "Tabular methods (Q-Learning, SARSA), Deep Q-Network (DQN), Soft Actor-Critic (SAC), Proximal Policy Optimization (PPO), and Twin Delayed DDPG (TD3). PPO provides stable on-policy learning, while SAC and TD3 do better in complex continuous control tasks."
        ),
    ]

    fileprivate static let agents: [FAQItem] = [
        FAQItem(
            question: "How do I save and load agents?",
            answer:
                "Pause training, open the menu on the Train page and choose Save Agent. Saved agents appear in the Library, where you can keep training them or evaluate them. Load Agent in the same menu brings one back to the Train page."
        ),
        FAQItem(
            question: "Can I export and share trained agents?",
            answer:
                "Yes. You can export one agent from its page in the Library, or all of them at once from Settings. Archives can be shared and imported on another device."
        ),
        FAQItem(
            question: "Can I use my agents on all my devices?",
            answer:
                "Yes. Turn on Sync with iCloud in Settings on each device. Saved agents sync with their charts and settings. Recent runs stay on the device until you keep them. The memory that DQN, SAC, and TD3 learn from stays too, so an agent refills it before it keeps learning on another device."
        ),
        FAQItem(
            question: "Where are my files stored?",
            answer:
                "Agents and checkpoints are saved on your device. With Sync with iCloud on, your saved agents are also in your private iCloud storage. You can also export an agent from its page in the Library.",
            hasAppFilesAction: true
        ),
    ]

    fileprivate static let speed: [FAQItem] = [
        FAQItem(
            question: "Why is training slow?",
            answer:
                "Training speed depends on the algorithm, environment complexity, and device hardware. Deep learning algorithms (DQN, SAC, PPO, TD3) use MLX for GPU acceleration. Try reducing buffer size or batch size if training is too slow, or turn off Live view. System Check in Settings measures how long training takes on this device and shows what is slowing it down."
        ),
        FAQItem(
            question: "What is MLX?",
            answer:
                "MLX is Apple's machine learning framework optimized for Apple Silicon. ExploreRL uses MLX through the Gymnazo library to run neural network computations efficiently on your device."
        ),
    ]
}
