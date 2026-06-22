# /debug — Root Cause Analysis Mode

## Quick Rules
- NEVER change code before completing the full trace
- State your hypothesis BEFORE looking at code
- Trace the FULL call chain from entry point to error
- Show the data shape at each step
- Only propose a fix after presenting evidence of root cause
- Wait for user confirmation before implementing any fix
- After fixing, run the full test suite

## If Cross-Service
Use parallel agents to trace both sides of the service boundary simultaneously.
