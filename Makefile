.PHONY: format check test

# Format all Dart files.
format:
	dart format .

# Check formatting and analyze the project.
check:
	dart format --set-exit-if-changed .
	flutter analyze

# Run tests.
test:
	flutter test
