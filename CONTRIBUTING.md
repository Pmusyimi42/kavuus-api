# Contributing to Kavuus Group

Thank you for your interest in contributing to Kavuus Group!

Kavuus is a group savings management application designed to help savings groups manage membership, contributions, payments, fines, leadership and financial records.

We welcome contributions from developers and other members of the community who want to help improve the project.

Before contributing, please read this document to understand our contribution process and expectations.

## Before You Start

Before working on a contribution:

1. Check the existing GitHub issues to see whether the problem or feature has already been reported.
2. For significant changes, open an issue first to discuss the proposed approach.
3. Wait for feedback before beginning major changes that could affect the project's architecture or business rules.
4. If you want to work on an existing issue, comment on it so the project maintainer knows you are working on it.

Please avoid opening duplicate issues or submitting large changes without prior discussion.

## Development Workflow

We use GitHub to manage contributions.

### 1. Fork the repository

External contributors should fork the Kavuus repository to their own GitHub accounts.

### 2. Clone their fork

Clone their fork to their local development environment.

### 3. Create a feature branch

Create a separate branch for each contribution. Use descriptive branch names, for example:

- `feature/member-profile`
- `fix/payment-allocation`
- `docs/update-readme`

Avoid making changes directly on the `main` branch or the project's shared development branch.

### 4. Make and test changes

Keep changes focused on the issue being addressed. Follow the existing project structure and coding conventions.

### 5. Commit changes

Use clear commit messages that explain what the commit accomplishes.

### 6. Submit a pull request

Push the feature branch to the contributor's fork and open a pull request against the appropriate branch in the original Kavuus repository.

## Coding Standards and Testing

Contributors are expected to:

1. Follow the existing project structure and coding conventions.
2. Write clear, readable and maintainable code.
3. Use descriptive names for classes, methods, variables and database fields.
4. Avoid introducing unnecessary dependencies.
5. Include or update automated tests for changes that affect application behaviour.
6. Ensure existing tests continue to pass before submitting a pull request.

### Financial and Business Logic

Kavuus handles member contributions, payments, fines, credit balances and financial obligations.

Changes affecting financial operations must:

- Preserve the accuracy and integrity of financial records.
- Include tests for normal, boundary and failure scenarios.
- Avoid bypassing existing payment verification and allocation rules.
- Consider database transactions, concurrency and duplicate processing where applicable.
- Never silently alter established financial or membership rules.

Significant changes to financial business rules must be discussed and approved by the project maintainer before implementation.

### Running Tests

Run the relevant test suite before submitting a pull request.

For Rails backend changes, use:

```bash
bin/rails test
```

Include the test results in your pull request description.

## Pull Request Review and Approval

All contributions must be submitted through pull requests.

Before a contribution is merged:

1. The pull request must clearly explain the problem being addressed and the proposed solution.
2. Relevant automated tests must pass.
3. The project maintainer must review the changes.
4. Requested changes must be addressed before approval.
5. The project maintainer has final authority to approve, request changes to, or reject a pull request.

Submitting a pull request does not guarantee that the contribution will be accepted.

### Project Ownership and Maintainer Authority

The project maintainer retains responsibility for:

- Project direction and architecture.
- Approval of changes to business and financial rules.
- Merging contributions into the official repository.
- Managing repository permissions and collaborators.
- Making final decisions on disputed technical approaches.

Contributing to Kavuus does not automatically grant repository write access, maintainer status or ownership of the project.

## Licence and Contributions

Kavuus Group is distributed under the GNU Affero General Public License v3.0 (AGPL-3.0).

By submitting a contribution, you agree that your contribution will be made available under the same AGPL-3.0 licence.

You retain the copyright to your original contributions. By submitting a contribution, you grant the project and recipients of the software the rights to use, reproduce, modify and distribute your contribution under the terms of the GNU Affero General Public License v3.0 (AGPL-3.0).

This does not transfer ownership of your copyright to the project maintainer.

Please do not submit code, documentation, images or other materials that you do not have the legal right to contribute.

All contributors must ensure that their submissions comply with the project's licence.

## Reporting Bugs and Suggesting Features

If you discover a bug or have an idea for improving Kavuus:

1. Check existing GitHub issues to avoid duplicates.
2. Open a new issue if the problem or suggestion has not already been reported.
3. Provide a clear description of the issue or proposed feature.
4. Include steps to reproduce bugs where possible.
5. Include relevant error messages or test results, but never share passwords, API keys, personal information or confidential financial records.

Feature requests should explain the problem they are intended to solve rather than prescribing only a technical solution.

## Questions and Discussions

For questions about contributing, technical discussions or proposed changes, use the GitHub issue tracker.

Please keep discussions respectful, constructive and focused on improving Kavuus.

Thank you for helping improve Kavuus Group!
