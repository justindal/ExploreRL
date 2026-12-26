import SwiftUI

struct FlappyBirdPage: View {
    var body: some View {
        EnvironmentPage(
            title: "Flappy Bird",
            intro:
                "Fly through the gaps in a stream of pipes. Gravity pulls the bird down, and each flap sends it back up. Touching a pipe, the ground or the top of the screen ends the episode.",
            observations: [
                "Bird height",
                "Bird vertical velocity",
                "Distance to the next pipe",
                "Height of the next gap's center",
            ],
            actions: [
                "2 discrete: Coast, Flap"
            ],
            rewards: [
                "+0.1 per step survived",
                "+1 more for each pipe passed",
                "−1 for a collision",
            ],
            tips: [
                "Only four numbers to observe, so a small network is enough",
                "One random flap can end a good run, so exploration should fade as the agent improves",
            ]
        )
    }
}

struct SnakePage: View {
    var body: some View {
        EnvironmentPage(
            title: "Snake",
            intro:
                "Eat food on a 12×12 board without hitting a wall or your own body. Every bite makes the snake one cell longer, so the game gets harder as the agent gets better.",
            observations: [
                "All 144 cells: empty, body, head or food",
                "The direction the snake is heading",
            ],
            actions: [
                "3 discrete, relative to the heading: Straight, Turn Right, Turn Left"
            ],
            rewards: [
                "+1 for eating food",
                "−0.01 for any other move",
                "−1 for a collision",
            ],
            tips: [
                "The small cost per move discourages going in circles",
                "Food is rare at first, so early progress is slow",
            ]
        )
    }
}

struct BrickBreakerPage: View {
    var body: some View {
        EnvironmentPage(
            title: "Brick Breaker",
            intro:
                "Move a paddle to keep a ball in play and clear a wall of 40 bricks. Where the ball meets the paddle sets its angle: the center sends it straight up, and the edges send it sideways.",
            observations: [
                "Ball position and direction",
                "Paddle position",
                "Which of the 40 bricks still stand",
            ],
            actions: [
                "3 discrete: Move Left, Stay, Move Right"
            ],
            rewards: [
                "+1 for each broken brick",
                "−1 for losing the ball",
            ],
            tips: [
                "The reward comes well after the paddle move that earned it, which makes it a step up from Cart Pole",
                "A perfect game earns 40",
            ]
        )
    }
}

struct TwentyFortyEightPage: View {
    var body: some View {
        EnvironmentPage(
            title: "2048",
            intro:
                "Slide numbered tiles around a 4×4 grid. Two equal tiles that meet merge into their sum, and a new tile appears after every move. The game ends when no move is left.",
            observations: [
                "16 values, one per cell",
                "Tiles are on a log scale, so 2, 4 and 8 are evenly spaced",
            ],
            actions: [
                "4 discrete: Up, Right, Down, Left",
                "The agent only picks moves that change the board",
            ],
            rewards: [
                "The sum of the tiles that merges create",
                "−1 when no move is left",
            ],
            tips: [
                "Rewards grow with the tiles, so a few big merges make up most of the score",
                "New tiles are random, so compare averages over many games",
            ]
        )
    }
}

struct MinesweeperPage: View {
    var body: some View {
        EnvironmentPage(
            title: "Minesweeper",
            intro:
                "Open every cell that hides no mine. An open cell shows how many of its neighbors are mines, and a cell that touches none opens its neighbors too. The first cell is always safe.",
            observations: [
                "Whether each cell is open",
                "The number each open cell shows",
            ],
            actions: [
                "1 discrete action per cell: 25 on the default 5×5 board",
                "The agent only picks closed cells",
            ],
            rewards: [
                "A share of +1 for the safe cells each move opens",
                "+1 more for opening the last safe cell",
                "−1 for opening a mine",
            ],
            tips: [
                "A won game always earns 2, on any board size",
                "Some boards need a guess, so even a perfect player can lose",
                "Start with the default board: larger ones have more actions and take longer to learn",
            ]
        )
    }
}

struct FallingBlocksPage: View {
    var body: some View {
        EnvironmentPage(
            title: "Falling Blocks",
            intro:
                "Place falling pieces so that they fill whole lines. Each action picks a turn and a column, and the piece drops straight down. The game ends when the next piece fits nowhere.",
            observations: [
                "The height of each column and the holes below its top",
                "The current piece and the next one",
                "Observe Every Cell in the settings shows the whole board instead",
            ],
            actions: [
                "1 discrete action per turn and column: 24 on the default board",
                "The agent only picks placements that fit",
            ],
            rewards: [
                "+1, +3, +5 or +8 for clearing one to four lines at once",
                "−1 when the next piece fits nowhere",
            ],
            tips: [
                "Holes are hard to clear, so a flat stack lasts longer",
                "Start with the default 6×12 board: a narrow board fills lines sooner, so rewards come earlier",
            ]
        )
    }
}

struct MetroRunPage: View {
    var body: some View {
        EnvironmentPage(
            title: "Metro Run",
            intro:
                "Run along three train tracks for as long as possible, dodging trains and barriers while the route changes from run to run. A crash ends the episode.",
            observations: [
                "The runner's speed, height, movement and active powers",
                "Up to 64 nearby trains, barriers, ramps and pickups",
            ],
            actions: [
                "5 discrete: Do Nothing, Left, Right, Jump, Roll"
            ],
            rewards: [
                "+0.01 per unit of distance",
                "−5 for a crash",
                "Coins earn nothing by default; Coin Reward in the settings changes that",
            ],
            tips: [
                "Set Curriculum to barriers to practice on simpler routes first",
                "By far the largest observation of the arcade games, with 2,089 values",
                "PPO is the default algorithm here",
            ]
        )
    }
}
