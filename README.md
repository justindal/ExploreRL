# ExploreRL

ExploreRL is a SwiftUI app for iOS and macOS that lets you visualize and experiment with reinforcement learning (RL). The project uses [Gymnazo](https://github.com/justindal/Gymnazo) for environments and utilities, as well as [MLX Swift](https://github.com/ml-explore/mlx-swift/) to leverage Apple Silicon and to implement reinforcement learning algorithms.

## Features

- Train RL agents in classic environments on-device
- Evaluate saved agents without further training
- Visualize agent behavior, rewards, and learning metrics in real time
- Watch an agent early, midway and finished, playing side by side, and share it as a video
- Keep checkpoints during a run, then go back to one or save it as its own agent (off by default)
- Stop a run early at a reward goal, when it stops improving, or after a set time (off by default)
- Save/Load trained agents with hyperparameters and weights
- Import/Export saved agents (share policies / Q-tables)
- Adjust hyperparameters (learning rate, gamma, epsilon, batch size, etc.)
- Save environment and training settings as presets, compare them, and import or export them
- View system info, performance benchmarks
- View educational pages for algorithms, environments, and RL concepts

## App Tabs

- Library: Browse, load, import, export, and delete saved sessions, evaluate agents without further learning, and keep presets
- Train: Configure environments and hyperparameters, then train with live charts/rendering
- Explore: In-app educational pages for algorithms, environments, and RL concepts
- Settings: System checks, benchmark tools, FAQ, import/export helpers, and app information

## Implemented Algorithms

- Q-Learning (tabular)
- SARSA (tabular)
- DQN
- PPO
- SAC
- TD3

Algorithm choices are filtered at runtime based on environment compatibility.

## Environment Coverage

ExploreRL supports the following environments from Gymnazo:

- Toy Text: `FrozenLake`, `FrozenLake8x8`, `Blackjack`, `Taxi`, `CliffWalking`, `KeyDoor`
- Classic Control: `CartPole`, `MountainCar`, `MountainCarContinuous`, `Acrobot`, `Pendulum`, `Drone`
- Box2D: `LunarLander`, `LunarLanderContinuous`, `CarRacing`, `CarRacingDiscrete`
- Arcade: `BrickBreaker`, `FlappyBird`, `Snake`, `2048`, `FallingBlocks`, `Minesweeper`, `MetroRunner-v0`

Metro Run uses the native Gymnazo port of the supplied Metro_Run simulator.
Select **Arcade → Metro Run** to train with PPO and a perspective viewer.
Environment settings include curriculum, physics ticks per decision, episode
duration, seed, and reward weights. These settings travel with saved sessions
and are restored for training and evaluation, including evaluation with rendering off.
The 100,000-step preset is a learning pilot, not a trained player or evidence
of transfer to the original game.


## Session Persistence

Saved sessions include:

- Environment ID and environment settings
- Algorithm type and training hyperparameters
- Training state/metrics
- Algorithm checkpoints (weights plus metadata)
- Up to four earlier versions of the agent from its training, without optimizer state
- Checkpoints of the run, if they were turned on, with optimizer state but without replay data

Checkpoints stay on the device. They are left out of iCloud sync, backups and exports.

Import/export is supported through archive files with `.xrlsession` extension.


## Dependencies

- `Gymnazo`
- `mlx-swift`
- `swift-collections`
- `swift-numerics`

## Getting Started

### Prerequisites

- macOS with Xcode 16+
- Apple Silicon for MLX operations
- iOS 18+ / macOS 15+

> Note: Training performance will vary by device. Devices with newer hardware and more memory will have a better experience. ExploreRL was tested on the following devices:
> - MacBook Pro M4 Pro  (14 CPU, 20 GPU)
> - iPad Pro (M2)
> - iPhone 17 Pro (A17 Pro)

### Open and Run

1. Place the Gymnazo checkout beside ExploreRL (`../Gymnazo`). The Xcode project uses this local package so unpublished environment changes are available.
2. Open `ExploreRL.xcodeproj` in Xcode and select the `ExploreRL` scheme.
3. Choose macOS on Apple Silicon or a supported physical iOS device for MLX execution.
4. Build and run. The iOS Simulator does not provide the required MLX Metal runtime.

### Command-Line Build

```bash
xcodebuild -scheme ExploreRL -destination "platform=macOS" build
```

## License

See [LICENSE](LICENSE).
