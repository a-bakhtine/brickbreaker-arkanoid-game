# Brick Breaker / Arkanoid-Style Game

This project is a simplified **Brick Breaker / Arkanoid** game written in **x86 assembly** for DOS.

The game includes:
- ball movement with wall, paddle, and brick collision handling
- a player-controlled paddle
- score and life tracking
- brick destruction
- power-ups including a **long paddle** and a **laser shot**

The program runs in **DOSBox** and is assembled using **TASM** and linked with **TLINK**.

## Gameplay

The goal is to keep the ball in play using the paddle and destroy as many bricks as possible.

Features:
- Ball movement and collision detection with walls
- Paddle movement using keyboard input
- Paddle collision zones that change the ball's horizontal velocity
- Brick collisions with automatic brick removal and score updates
- Life reset when the ball falls off the screen
- Unlockable power-ups:
  - **Long paddle**
  - **Laser projectile**

## Controls

- **A / a** — move paddle left
- **D / d** — move paddle right
- **1** — activate long paddle power-up (available once every 50 points after the last power-up activation)
- **2** — activate laser power-up (available once every 50 points after the last power-up activation)
- **Esc** — quit the game

## Setup and Run

### 1. Open DOSBox

Launch DOSBox.

### 2. Mount the project folder

Mount the folder containing your files. Example:

```dos
mount c c:\path\to\your\project
c:
```

Replace `c:\path\to\your\project` with the actual location of your project folder.

### 3. Assemble the source file

Run:

```dos
tasm bricks
```

This assembles `bricks.asm` into an object file.

### 4. Link the program

Run:

```dos
tlink bricks util_br
```

This links your program with the provided utility object file and creates the executable.

### 5. Run the game

Run:

```dos
bricks
```


## Note
This project was built as a low-level programming exercise in x86 assembly, with the main gameplay logic implemented in `bricks.asm` and supporting utility routines provided through `util_br.obj`. It is intended to be assembled and run in a DOS environment such as DOSBox.