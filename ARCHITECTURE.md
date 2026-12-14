# Architecture

The pure Dart engine uses zero-based row-major cell indices and nine-bit masks. The model validates every answer and cage partition. Solver searches with minimum remaining values after unit propagation and exact cage matching. SearchLimit aborts a search without inferring uniqueness.

Logic independently simulates human deductions and emits a trace for grading and hints. Each elimination shrinks a mask. Rule of 45 compares the total of cages contained in or touching a unit with 45. Outies use distinct-digit combinations only when all remaining cells see one another. Generator removes clues or merges adjacent cells of a seeded solution, discarding ungraded and non-unique boards.

Game stores editable positions separately from immutable puzzles. Each edit captures values and notes as one transaction. Undo cannot refund a mistake or elapsed time. History retains up to 150 positions.
