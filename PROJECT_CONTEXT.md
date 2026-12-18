# Kavuus Group — Project Context

> **Purpose:** This is the central handover and progress-tracking document for the Kavuus Group product. Read it before making changes in a new development conversation.
>
> **Last updated:** 3 December 2026
> **Documentation status:** Initial version compiled from verified conversation history and code snippets supplied during development. The private WSL repositories were not mounted for direct inspection during this update. Items marked **VERIFY IN REPOSITORY** must be checked against the current files before relying on them as a statement of current code.

---

## 1. Project overview and objectives

Kavuus Group is a savings group management system being developed for a group whose members make regular contributions and receive a rotating financial dispatch/advance.

The product is intended to support:

- Public membership applications and controlled member onboarding.
- Individual member accounts and membership numbers.
- Monthly contributions and instalment payments.
- Payment verification and allocation.
- Dispatches/advances, repayments and fines.
- Member credit balances and a complete transaction history.
- Leadership and member dashboards.
- Financial reports, reconciliation and auditability.

The long-term objective is to complete a working product while helping the owner become an independent frontend developer.

### Learning and collaboration requirements (important)

These are project requirements, not optional preferences.

**Frontend learning**

- The owner wants to become competent in HTML, CSS and vanilla JavaScript before moving to React or another frontend framework.
- The owner should write and understand the frontend code.
- Teach DOM manipulation, events and event listeners, forms and validation, arrays and objects, Fetch API/backend integration, responsive CSS and layouts.
- Guide implementation in small steps. Ask the owner to write meaningful parts, then review, debug and explain them.
- Do not routinely generate entire frontend features or replace the owner's work with a complete solution.
- Do not let backend work continually displace frontend learning. Keep a visible frontend learning track and return to it as planned.

**Backend collaboration**

- Continue assisting with the Rails API, PostgreSQL, database design, authentication, API endpoints, server-side business rules and tests.
- Explain the purpose of each step and the reason for important code decisions.
- Prefer one small step at a time. Wait for the owner to share command output or code before proceeding.
- Use VS Code for editing instructions; do not recommend `nano`.
- Do not claim a change, test, commit or push succeeded until the owner shares confirming output.

**Conversation continuity**

- Update this document after significant milestones.
- Before a conversation becomes too long, prepare a concise handover containing the current task, exact next action, changed files, test status and Git state.
- A new conversation must read this document first and continue from the last verified position rather than restarting or redesigning completed work.

---

## 2. Repositories and technology stack

The project uses separate frontend and backend repositories.

| Area | Repository | Role |
|---|---|---|
| Frontend | `Pmusyimi42/kavuus-group` | Existing HTML/CSS/vanilla JavaScript website |
| Backend | `Pmusyimi42/kavuus-api` | Rails API and PostgreSQL database |

Both repositories are private. Repository contents were not directly mounted or inspected in the session that produced this initial document. The status below is based on the development history and code supplied in conversation.

### Backend stack

- Ruby 3.3.8
- Rails 8.1.4
- PostgreSQL 18.6
- Rails API application generated with `rails new kavuus-api --api -d postgresql`
- Rails authentication generator used for account/password/session foundations.
- Rails tests use Minitest.
- Database schema dump uses **SQL format** (`db/structure.sql`) because the project has a custom PostgreSQL sequence for membership numbers.

Relevant Rails configuration recorded during development:

```ruby
config.api_only = true
config.active_record.schema_format = :sql
config.middleware.use ActionDispatch::Cookies
config.middleware.use ActionDispatch::Session::CookieStore
```

`ApplicationController` was changed to inherit from `ActionController::Base` to support generated browser authentication controllers. Public API controllers currently inherit directly from `ActionController::API`.

### Frontend stack

- React (planned frontend framework).
- JavaScript.
- HTML and CSS.
- Existing frontend repository currently contains HTML/CSS/vanilla JavaScript.
- Future frontend development will progressively transition to React.


### Local development environment

The owner develops in Ubuntu/WSL, under `~/repos`, using VS Code. Recorded backend setup includes Ruby 3.3.8, Rails 8.1.4, PostgreSQL 18.6 and Node 24.22.1. Verify installed versions if they become relevant to a setup issue.

---

## 3. Established business rules

This section records rules agreed during product design. A rule being documented does **not** mean it has already been implemented.

### Membership and governance

- Each member has an individual login account.
- Membership numbers follow `KAV-0001`, `KAV-0002`, etc. They are automatically assigned on activation, permanent and never reused. PostgreSQL sequence gaps after rollbacks are acceptable.
- New applicants submit a membership application.
- Only an active Chairperson or active Vice Chairperson may view, approve or reject pending membership applications.
- Either office-holder may act independently; the other office-holder does not need to countersign.
- A reviewer must be an active member with a current Chairperson or Vice Chairperson appointment.
- Treasurer, Secretary, Ordinary Members, suspended members and former office-holders are not authorized to review applications.
- An applicant does not receive a user account merely by submitting an application.
- After approval, an activation link can be generated for the applicant.
- Activation tokens expire after 24 hours. Store only the token digest, not the raw token.
- Successful activation creates the User account and Member record.
- Rejected applications remain in the database for history.
- A rejected applicant may apply again using the same email address. The old rejected record remains unchanged and a new pending application is created.
- Pending and approved applications must not have duplicate email addresses.

### Group contribution and dispatch rules

- Monthly contribution: **KSh 2,000 per member**.
- Every member contributes KSh 2,000 monthly, whether or not they have received a dispatch.
- Dispatch amount: **KSh 80,000**.
- One member receives a dispatch in each four-month cycle.
- The first contribution cycle ran from 6 January 2026 to 5 May 2026, followed by the first dispatch on 6 May 2026.
- Each subsequent contribution cycle runs for four calendar months.
- Cycle 2 runs from 6 May 2026 to 5 September 2026, followed by dispatch on 6 September 2026.
- Cycle 3 runs from 6 September 2026 to 5 January 2027, followed by dispatch on 6 January 2027.
- Subsequent cycles follow the same four-month schedule.
- Each cycle ends on the day before the next dispatch date.
- Cycle dates are calculated from the original 6 May 2026 dispatch anchor to avoid date drift.
- Kavuus automatically generates four-month cycles.
- Cycle generation does not require Chairperson approval.
- The Chairperson manages rotation schedules independently of cycle creation.
- Cycle generation must be idempotent to prevent duplicate cycles.
- A dispatch is a scheduled payout from shared group funds, not an individual loan.
- Receiving a dispatch does not create a separate individual repayment balance.
- Every member continues making ordinary monthly contributions after receiving a dispatch.
- Individual contributions remain recorded against their respective members.
- Verified contributions replenish the shared group fund.
- Unspent funds remain in the group reserve and carry forward into subsequent cycles.
- The group reserve is separate from individual member credit.
- The group fund ledger records contribution inflows, dispatch outflows and reserve balances.
- Dispatch records identify the recipient, amount, date and cycle.
- Each member may receive a maximum of one dispatch per cycle.
- The first rotation round must be completed before anyone receives a second dispatch.
- The initial rotation follows the order already established by the group.
- The active Chairperson establishes the rotation order for future rounds.
- Rotation schedules record their creator and creation date.
- Historical rotation schedules and completed dispatch records must be preserved.
- Dispatch-related late fines and their assessment rules remain to be finalized.
- Members joining after a rotation schedule has been established become eligible for inclusion in the next rotation round, not the current one.
- Fine collections must be accounted for separately from ordinary monthly contributions.
- Fine collections are not automatically included in funds available for dispatches.
- Any future use of fine collections to finance dispatches requires an explicit group policy decision.
- The opening group fund balance at the beginning of the first contribution cycle on 6 January 2026 was KSh 0.
- The first KSh 80,000 dispatch was issued on 6 May 2026.
- Historical contribution collections must be reconciled against actual verified financial records, not assumed contribution totals.
- Applying member credit to a contribution is an internal transfer into the shared fund, not a new cash receipt.
- As of 16 December 2026, two dispatches have been completed.
- The third dispatch is scheduled for 6 January 2027.
- Cycle 1 covered January–April 2026 contributions.
- Cycle 2 covered May–August 2026 contributions.
- Cycle 3 covers September–December 2026 contributions.
- Completed dispatches must be recorded separately from future scheduled dispatches.
- The RotationEntry identifies the member scheduled to receive a dispatch in a cycle.
- The Dispatch record identifies the member who actually received the funds, the amount paid, the actual payment date and the official who recorded it.
- The Cycle does not directly store a recipient; its scheduled recipient is determined by the published rotation schedule.
- Every published RotationEntry must be assigned to a specific Cycle.
- A cycle can have only one scheduled recipient across published rotation schedules.
- Publishing a rotation schedule locks its member order and cycle assignments.

**Open business rule:**
- The policy for a member exiting after receiving a dispatch but before the first rotation round is complete must be agreed before implementation.


### Group Fund Ledger

- The shared dispatch fund has a separate, auditable financial ledger.
- Verified payment allocations to monthly contributions increase the group fund.
- Member credit applied to monthly contributions transfers value into the group fund without creating a second cash receipt.
- Fine collections are excluded from the dispatch fund.
- Individual member credit remains separate until applied to a contribution.
- Actual dispatch payments reduce the group fund.
- Unspent funds remain in the group reserve and carry forward.
- The available fund is calculated from ledger transactions, not a manually editable balance.
- Every ledger entry must reference its originating financial record where applicable.
- Contribution inflows reference their PaymentAllocation.
- Credit transfers reference their MemberCreditTransaction.
- Dispatch outflows reference their Dispatch.
- Historical transactions cannot be edited or deleted.
- Corrections must use documented reversing or adjustment entries.
- Duplicate source transactions must not create duplicate ledger entries.
- Ledger entries must be created within the same database transaction as their originating financial operation.
- The opening group fund balance on 6 January 2026 was KSh 0. A zero-value ledger transaction is not required to represent this opening balance.
- Historical contribution collections and dispatches must be reconciled against actual financial records before importing them.

### Payment recording and verification

- Supported payment methods: M-Pesa, cash and bank transfer.
- A payment is recorded as `pending`.
- An authorized official checks the evidence and either verifies or rejects the payment.
- Only verified payments may be allocated.
- Pending and rejected payments must not affect contribution/fine balances or member credit.
- Payment receipt and payment allocation are separate records.
- Financial records must be traceable and not casually deleted.
- Actual authorization of payment verification depends on the future roles/permissions module. Until then, transition methods may be implemented without claiming that authorization is complete.

### Payment allocation priority

When allocating a verified payment:

1. Clear the member's oldest outstanding fines first.
2. Then clear the oldest outstanding monthly contributions, oldest month first.
3. Only after **all fines and all contribution obligations** are cleared may any excess become member credit.
4. If any fines or contribution obligations remain outstanding, do not create member credit.
5. A member may pay a contribution in instalments.
6. A contribution is cleared only when its full amount due has been paid.

Allocation must be transactional and protected against concurrent requests. The service must ensure that a payment can only be allocated to obligations belonging to the same member.

### Late contribution fines

- Contribution deadline: the **5th** of each month.
- No late fine is assessed before the 6th.
- On the 6th, if that month's contribution is not fully paid by the 5th, assess a **KSh 100** fine.
- On each subsequent 6th, assess another KSh 100 for that same contribution if it remains not fully paid by the previous 5th.
- A partial contribution payment does not prevent the fine. Only full clearance by the 5th avoids that month's fine.
- Each contribution month is tracked independently.
- Example: if November and December contributions are unpaid, on 6 November assess KSh 100 for November; on 6 December assess another KSh 100 for November if it is still unpaid by 5 December, and assess KSh 100 for December if December is still unpaid by 5 December.
- Once a contribution is fully cleared, it stops accruing future fines. Previously assessed fines remain payable; paying the contribution later does not erase a fine already assessed.
- Fine assessment must be idempotent: repeated runs for the same contribution and assessment date must not create duplicate fines.

### Member credit rules (agreed, implementation not yet complete)

- Member credit is created only from excess money remaining after all fines and contribution obligations have been cleared.
- When a new monthly contribution becomes due, available member credit is automatically applied to that contribution.
- The agreed example: KSh 5,000 credit less a KSh 2,000 contribution leaves KSh 3,000 credit; no new deposit is needed for that fully covered contribution.
- If credit is less than KSh 2,000, use the available credit and leave the unpaid contribution balance outstanding.
- Every credit increase and deduction must be recorded as an auditable transaction. Do not silently overwrite a balance.
- Credit must not be deducted twice for the same contribution.
- The exact scheduling/trigger for creating monthly obligations and applying credit still needs to be implemented and tested.
- The proposed `MemberCreditTransaction` model is currently being designed and must not be treated as migrated or production-ready yet.

### Other fines discussed

- KSh 100 for a missed official meeting.
- KSh 100 if the KSh 2,000 contribution is not paid by the 10th was also discussed in the earlier group rules. **VERIFY/RECONCILE:** This earlier rule appears to differ from the later, more detailed monthly late-fine rule using the 5th/6th. Do not implement both or assume they are the same without confirming the group's intended policy.
- KSh 100 late disbursement fine per month was also discussed. Dispatch repayment rules and how this fine is assessed remain to be designed.

---

## 4. Database design and implementation status

The following reflects models/migrations described or shown during development. Verify current `db/structure.sql`, models and migrations in the repository before modifying the database.

### Existing membership/account tables

**User**
- Uses `has_secure_password`.
- Has many sessions.
- Has one member.
- Has one activated membership application through `activated_user_id`.
- Email address is normalized by stripping whitespace and lowercasing.

**Member**
- Belongs to User.
- Fields include membership number, full name, phone number, date joined and status.
- Status values recorded: `pending`, `active`, `suspended`, `exited`.
- Membership number assigned using PostgreSQL sequence `membership_number_seq`.
- Unique membership number and unique user association.
- Has many monthly contributions and payments.
- Has many verified payments through `verified_by_id`.
- Has many payment allocations through payments.
- Member deletion is restricted by dependent financial records.

**MembershipApplication**
- Fields include full name, phone number, email address, status, reviewer (`reviewed_by_id`), review timestamp (`reviewed_at`), activation timestamp, activation token digest/expiry and activated user.
- Status values: `pending`, `approved`, `rejected`.
- Conditional unique email index for `pending` and `approved` records.
- Rejected applications may reuse an email address in a new application.
- Activation token digest is unique; token expiry is 24 hours.
- `activated_user_id` references users and is unique.
- Model methods include activation-token generation, token validation and account activation.
- Activation is protected by a row lock/transaction and creates the User and Member together.

### Financial tables

**MonthlyContribution**
- Belongs to Member.
- Fields: `member_id`, `contribution_month`, `amount_due`.
- Amount due defaults to KSh 2,000.
- Unique index on `[member_id, contribution_month]`.
- Contribution month must be the first day of the month.
- Current model has calculations for amount paid, outstanding balance and verified payment amount by a cutoff date.

**Payment**
- Belongs to Member.
- Fields include amount, payment date, payment method, optional reference number, status, verification timestamp and verifier (`verified_by_id`).
- Payment methods: `mpesa`, `cash`, `bank_transfer`.
- Statuses: `pending`, `verified`, `rejected`.
- Reference number has a unique partial index when present.
- `verify!` and `reject!` only allow a pending payment to transition.
- Verified payments require verifier and verification timestamp.
- Only verified payments may be allocated.

**PaymentAllocation**
- Belongs to Payment.
- Belongs to polymorphic `allocatable` target.
- Fields: `payment_id`, `allocatable_type`, `allocatable_id`, `amount`.
- Current validation checks positive amount, verified payment, total allocations not exceeding payment amount, and contribution allocations not exceeding contribution amount.
- Current aggregate model validations are not concurrency-safe by themselves. The allocation service must use database transactions and appropriate row locks, and recheck balances while locked.
- Fine allocations need to be supported in the allocation logic and validated consistently.

**Fine**
- Belongs to Member and MonthlyContribution.
- Fields include amount and assessment date.
- Positive amount required.
- Fine member must match the owner of the linked contribution.
- Unique index on `[monthly_contribution_id, assessed_on]` prevents duplicate fine assessments for the same contribution/date.

**MemberCreditTransaction — generated and under design; not yet migrated**
- A Rails generator created the migration, model, test file and fixture.
- The migration was edited to include member, transaction type, positive decimal amount, transaction date, description, optional payment reference and optional monthly contribution reference, plus database check constraints for positive amount and valid `credit`/`debit` type.
- The model was edited to belong to Member, optionally belong to Payment and MonthlyContribution, validate transaction type/amount/date, and ensure referenced payment/contribution belongs to the same member.
- The migration has **not** been run according to the last confirmed conversation state.
- The Member association `has_many :member_credit_transactions, dependent: :restrict_with_error` was proposed but had not yet been confirmed as added.
- Duplicate debit protection and transaction-service behavior still need design/testing.

### Monthly fine eligibility

- Monthly contribution due date: 5th of each month.
- Fine assessment date: 6th of each month.
- Monthly late-payment fine: KSh100.
- Members whose membership starts on or before the 5th are liable for that month's contribution.
- Members whose membership starts on or after the 6th begin contributing the following month.
- A member must have joined by the 5th to qualify for that month's late-payment fine.
- Partial payment does not prevent a fine.
- Payments received after the 5th do not prevent that month's fine.
- Recurring fines continue on subsequent assessment dates while the contribution remains unpaid.
- Fine creation is idempotent per contribution and assessment date, protected by a database unique index.

Latest verification:
- Fine assessment tests: 11 runs, 20 assertions, 0 failures.
- Full test suite: 244 runs, 728 assertions, 0 failures, 0 errors, 0 skips.

### Database schema format

- `config.active_record.schema_format = :sql`.
- `db/structure.sql` is authoritative because the custom PostgreSQL membership sequence is not represented reliably in `schema.rb`.
- `db/schema.rb` was deleted and its deletion committed/pushed during earlier cleanup. Do not recreate it casually.
- Confirm migrations and structure dump remain in sync after every migration.

---

## 5. API endpoints

### Implemented and tested

| Method | Endpoint | Purpose | Status |
|---|---|---|---|
| POST | `/api/membership_applications` | Submit a public membership application | Implemented; controller tests passed |
| POST | `/api/membership_activations` | Activate an approved applicant's account using token and password | Implemented; controller tests passed |

The membership application endpoint accepts full name, phone number and email address. It does not permit the applicant to set status or approval metadata.

The activation endpoint accepts token, password and password confirmation. On success it returns membership number, full name and status.

### Not yet implemented / not confirmed

- Login/logout API contract for the frontend.
- Member profile/dashboard endpoints.
- Monthly contribution obligation creation endpoint/service.
- Payment submission endpoint.
- Payment verification/rejection endpoints.
- Payment allocation service/endpoint.
- Member credit ledger/balance endpoints.
- Fine reporting endpoints.
- Dispatch and repayment endpoints.
- Leadership dashboards and financial reports.
- Reconciliation endpoints.

Do not invent endpoint paths or claim these exist until verified in `config/routes.rb` and controller tests.

---

## 6. Frontend features and status

Frontend repository: `Pmusyimi42/kavuus-group`.

The conversation history describes an existing HTML/CSS/JavaScript frontend with:

- A modern blue visual style.
- Teal header.
- Tagline: **“Together We Grow”**.
- Public-facing sections already styled.
- Wording intended to allow the group to grow beyond its initial 11 members.
- Member dashboard concept/mockup showing member information, payments/contributions and dispatch status.
- Leadership dashboard concept/mockup with member/application information, announcements and responsibilities.

**VERIFY IN REPOSITORY:** The exact current pages, components, JavaScript functionality, responsive behavior, forms and dashboard implementation were not directly inspected for this document. Treat dashboard items as previously discussed mockups/concepts until the actual frontend repository is reviewed.

Frontend learning priorities:

1. Understand the existing HTML structure and semantic elements.
2. Build responsive layouts with CSS and understand layout decisions.
3. Select DOM elements and update the page with JavaScript.
4. Work with events and event listeners.
5. Build forms and client-side validation.
6. Understand arrays and objects for displaying group/member data.
7. Use Fetch API to call the Rails API and handle success/errors.
8. Connect real membership application and account activation flows.
9. Build member and leadership dashboard features progressively.
10. Use React for frontend development. Continue teaching HTML, CSS and JavaScript fundamentals alongside React development. Guide implementation progressively so the owner understands the code rather than merely copying complete solutions.

---

## 7. Backend features: completed, in progress and outstanding

### Implemented (conversation-confirmed; tests passed at the time)

- Rails API application created and PostgreSQL configured.
- Rails authentication generator run; User model and session foundation exist.
- Member model and permanent membership-number sequence implemented.
- Membership application model, validations and partial unique email index implemented.
- Activation-token generation, digest storage, 24-hour expiry and account activation implemented.
- Public membership application submission API implemented.
- Membership activation API implemented.
- MonthlyContribution model and migration implemented.
- Payment model and migration implemented, including pending/verified/rejected workflow methods.
- PaymentAllocation model and migration implemented with initial validations.
- Fine model and migration implemented.
- FineAssessmentService implemented to assess KSh 100 fines on the 6th for contributions not fully paid by the 5th.
- Fine assessment service locks each contribution while assessing and uses a unique index to prevent duplicate same-date fine records.

### Latest verified tests

Latest targeted financial test command:

```bash
bin/rails test test/models/fine_test.rb test/models/payment_allocation_test.rb test/models/payment_test.rb test/models/monthly_contribution_test.rb test/services/fine_assessment_service_test.rb
```

Latest reported result:

```text
43 tests, 60 assertions, 0 failures, 0 errors, 0 skips
```

Earlier focused tests:
- Membership application model: 12 tests, 29 assertions, passed.
- Membership application API: 6 tests, 25 assertions, passed.
- Membership activation API: 5 tests, 17 assertions, passed.
- Fine model: 6 tests, passed.
- Fine assessment service: 8 tests, 14 assertions, passed.

**Known test issue:** An earlier full test-suite run had five generated `PasswordsControllerTest` failures involving labels/flash messages. This was deferred as a separate generated browser-auth/UI issue. The latest 43-test run was the targeted financial suite, not proof that the entire test suite passes.

### In progress

- Member credit ledger model/migration design.
- Automatic credit application to each new monthly contribution.
- Payment allocation service that allocates fines first, contributions second, and excess to credit last.
- Integration of fine allocations into the polymorphic allocation workflow.

### Outstanding backend work

1. Finish and test MemberCreditTransaction model/migration.
2. Design idempotent monthly contribution generation.
3. Apply available member credit automatically to each new monthly contribution.
4. Build transactional, concurrency-safe payment allocation service.
5. Ensure a verified payment can only fund the same member's obligations.
6. Ensure credit is created only after all obligations are cleared.
7. Add immutable/auditable financial transaction behavior and prevent duplicate credit deductions.
8. Build dispatch, repayment and associated fine logic.
9. Build reports and reconciliation.
10. Complete remaining roles and permissions, including authorized payment verification.
11. Complete login/session API and frontend authentication integration.
12. Connect frontend pages to API.
13. Add comprehensive request/service/model tests.
14. Security review, deployment and production configuration.

---

## 8. Important technical decisions

- **Rails API + PostgreSQL:** backend is a separate Rails API; frontend remains a separate HTML/CSS/JavaScript project.
- **React selected:** The frontend architecture decision was updated on 7 December 2026 to React + Rails API + PostgreSQL. React is not yet implemented. Continue teaching HTML, CSS and JavaScript fundamentals alongside React development.
- **Membership activation:** account creation occurs after approval and token activation, not at application submission.
- **Token security:** only token digest is stored; raw token is returned/sent only for activation. Expiry is 24 hours.
- **Membership number sequence:** PostgreSQL sequence provides unique concurrent numbering; gaps after rollback are acceptable.
- **SQL schema dump:** use `db/structure.sql` to preserve PostgreSQL-specific sequence and database details.
- **Payment receipt vs allocation:** Payment records receipt; PaymentAllocation records where verified money was applied.
- **Credit ledger:** record every credit and debit as a transaction; derive balance from ledger entries rather than manually changing a stored balance.
- **Fine assessment:** each contribution can receive one fine per assessment date; unique DB index is the final duplicate safeguard.
- **Transactional finance:** allocation and credit application must run in database transactions and use consistent row-locking strategy. Current model-level sum validations alone do not prevent concurrent over-allocation.
- **Role authorization deferred:** business transition methods may be developed first, but actual permissions must be enforced server-side when roles/permissions are implemented.
- **Preserve financial history:** avoid casual deletion; use restrictive associations and auditable records.

---

## 9. Current development position and exact next task

### Current Git position

- Backend repository: `Pmusyimi42/kavuus-api`.
- Last known branch: `feature/chairman-application-approval`.
- Last previously confirmed pushed commit: `0d80307 Add automatic fine assessment service`.
- Current working tree has uncommitted and untracked changes.
- The current branch, latest commit and remote status have not been rechecked.
- No new commit or push has been confirmed.
- Do not stage, commit or push without the owner's approval.

### Current milestone: Payment distributions and automatic allocation

The payment workflow has been redesigned to support one payer paying for multiple members.

Agreed architecture:

- `Payment` records the payer and the total amount submitted.
- `PaymentDistribution` records each recipient and their declared share.
- One recipient may appear only once per payment.
- The sum of all distributions must equal the declared payment amount.
- The payer and recipient may be different members.
- The payer does not select individual fines or contributions.
- Pending payments do not affect financial obligations or member credit.
- If the actual amount received differs from the declared amount, reject the entire payment. Do not silently edit the amount or distributions.
- If the amount matches, verify the payment and automatically allocate each recipient's share.
- Allocation priority: oldest outstanding fines, then oldest monthly contributions, then remaining amount as member credit.
- `PaymentAllocation` records the amount applied to a fine or contribution and references its `PaymentDistribution`.
- `MemberCreditTransaction` records excess credit for the relevant recipient.

### Current implementation

The following code has been supplied and reviewed during this development conversation. Confirm against the repository before relying on it as the final state.

- `app/models/payment_distribution.rb`
  - Belongs to Payment and recipient Member.
  - Requires a positive amount.
  - Prevents duplicate recipients within one payment.
  - Locks the payment when creating, changing or deleting a distribution.
  - Prevents distribution changes after payment review.

- `app/models/payment.rb`
  - Supports pending, verified and rejected statuses.
  - Has `review!` as the controlled review workflow.
  - Records actual received amount, reviewer and review timestamp.
  - Rejects a payment when actual amount differs from declared amount.
  - Requires distributions to total the payment amount before verification.
  - Verifies the payment before invoking the allocation service.
  - Prevents direct status changes outside `review!`.
  - Prevents ordinary modifications after review.

- `app/models/payment_allocation.rb`
  - Belongs to Payment, PaymentDistribution and a polymorphic obligation.
  - Supports Fine and MonthlyContribution allocations.
  - Validates payment verification, payment/distribution ownership, recipient ownership and allocation limits.

- `app/services/payment_allocation_service.rb`
  - Locks the payment, distribution and individual obligations.
  - Prevents duplicate processing of a distribution.
  - Allocates fines first, then monthly contributions, then remaining credit.
  - Uses database transactions.

- `app/models/member_credit_transaction.rb`
  - Supports credit and debit ledger entries.
  - Credit entries must belong to a recipient in the payment distributions.
  - Debit entries must reference either a fine or a monthly contribution.
  - Available credit is calculated from ledger entries.

### Migrations not yet applied

The following migrations were last confirmed pending:

- `20261203140635_create_member_credit_transactions.rb`
- `20261204074201_create_payment_distributions.rb`
- `20261204101624_add_received_amount_to_payments.rb`
- `20261204103045_add_payment_distribution_to_payment_allocations.rb`
- `20261204110749_add_review_details_to_payments.rb`

Do not run migrations until the design and tests have been reviewed and the owner explicitly approves.

`db/structure.sql` remains authoritative because the project uses PostgreSQL-specific features.

### Tests and verification status

Syntax checks reported `Syntax OK` for:

- `app/models/payment.rb`
- `test/models/payment_test.rb`
- `app/services/payment_allocation_service.rb`
- `app/models/payment_distribution.rb`
- `app/models/member_credit_transaction.rb`
- `test/models/member_credit_transaction_test.rb`

Payment tests cover:

- Valid and invalid payment attributes.
- Successful verification and allocation.
- Rejection when actual amount differs.
- Distribution total mismatch.
- Preventing repeated reviews.
- Preventing modifications after review.
- Preventing direct status changes.
- Allowing ordinary edits while pending.

Payment allocation tests cover:

- Verified payment allocation.
- Rejected payment allocation prevention.
- Payment and obligation amount limits.
- Allocating one payment across multiple contributions.
- Paying another member's contributions.

A duplicate-processing test has been added, but its syntax and execution have not yet been confirmed.

**Important:** The test suite has not yet been run against the current changes. Syntax checks are not proof that tests pass. No migrations have been applied.

### Exact next steps

1. Finish reviewing `PaymentAllocationService` and `PaymentAllocation` tests.
2. Add and verify a rollback test proving that a failure during allocation rolls back the entire payment review.
3. Review `MemberCreditTransaction` immutability and safe credit-debit processing.
4. Inspect all pending migrations and reconcile them with the models and tests.
5. Run the relevant tests after the owner approves applying migrations.
6. Inspect `db/structure.sql` after migrations.
7. Review `git status` and the complete diff.
8. With the owner's approval, commit and push this coherent payment-workflow milestone to the feature branch.
9. Update this document with the confirmed test results, commit and push status.

### Conversation handover

Continue with small, explained coding steps. Do not assume a command succeeded without its output. Do not run migrations, stage files, commit or push without explicit approval.

The immediate next task is to finish the allocation rollback test. The owner is working in VS Code under `~/repos/kavuus-api`.

### Current Git position (last confirmed)

- Backend repository: `Pmusyimi42/kavuus-api`.
- Branch: `feature/chairman-application-approval`.
- Latest confirmed pushed commit: `0d80307 Add automatic fine assessment service`.
- Previous financial milestones include:
  - `fc33d61 Add fine model and validations`
  - `da5c4c4 Add financial contributions and payment allocations`
- Earlier membership/API commits include:
  - `6f9e760 Add membership account activation`
  - `2105164 Add membership application submission API`
  - `1932934 Add membership application lifecycle validations`
  - `ffbe7a3 Initial Rails API setup with membership applications`
- An additional cleanup commit removed obsolete `db/schema.rb`; exact hash not recorded here.
- No pull request had been created; the plan was to continue on the feature branch and open a PR when the financial module is ready.
- **VERIFY IN REPOSITORY:** Git status and latest remote commit were not checked in this session.

### Current uncommitted work (last confirmed conversation position)

The owner had generated `MemberCreditTransaction`:

- `db/migrate/20261203140635_create_member_credit_transactions.rb`
- `app/models/member_credit_transaction.rb`
- `test/models/member_credit_transaction_test.rb`
- `test/fixtures/member_credit_transactions.yml`

The migration was edited to include:
- Required member reference.
- Required transaction type.
- Positive decimal amount (`precision: 10, scale: 2`).
- Required transaction date.
- Optional description.
- Optional payment reference.
- Optional monthly contribution reference.
- Database check constraints for `amount > 0` and transaction type in `credit`, `debit`.
- Index on member and transaction date.

The model was edited to include:
- `belongs_to :member`
- optional `belongs_to :payment`
- optional `belongs_to :monthly_contribution`
- validations for type, positive amount and transaction date
- validations ensuring linked payment/contribution belongs to the same member.

The assistant then asked the owner to add this association to `app/models/member.rb`:

```ruby
has_many :member_credit_transactions,
         dependent: :restrict_with_error
```

**The owner has not yet confirmed making this Member association change.** The migration has not been run. No tests for MemberCreditTransaction have been reported. The generated fixture may need review.

### Exact next step for the next conversation

1. Resume by asking whether the owner has added the `has_many :member_credit_transactions` association to `app/models/member.rb`. If not, guide them to add it in VS Code.
2. Inspect the current versions of:
   - `app/models/member_credit_transaction.rb`
   - `db/migrate/20261203140635_create_member_credit_transactions.rb`
   - `app/models/member.rb`
3. Review the credit-ledger design before migration, especially:
   - whether a credit transaction must be linked to a payment, a contribution, or neither for adjustments;
   - how to prevent duplicate credit deductions for the same monthly contribution;
   - whether to use an idempotency key or a unique partial index for contribution debits;
   - how to ensure a credit transaction cannot exceed available member credit under concurrent requests;
   - whether transaction types should include only `credit`/`debit` or require a separately audited adjustment type.
4. Write model tests for valid credit/debit transactions, positive amount, valid type, required date, member/payment ownership and member/contribution ownership.
5. Only after the model/migration design and tests are satisfactory, run the migration and verify `db/structure.sql`.
6. Then design and implement the credit ledger service and automatic monthly credit deduction.
7. Continue with the payment allocation service.

Do not jump directly to writing the full allocation service before the credit ledger rules are properly modeled and tested.

---
### Security audit and remediation checklist


**Audit status:** Initial security audit completed on 10 December 2026. The agreed API login eligibility rules have been implemented and tested: pending members and users without a Member record cannot log in, while suspended and exited members can. Other security findings and remediation items remain subject to review and implementation.


#### A. Agreed authentication and membership-access policy

The following access policy has been explicitly approved:

| Member/account status | Login | Permitted access |
|---|---|---|
| Active | Yes | Own account and authorized group operations according to role |
| Suspended | Yes | Own account and historical financial information only |
| Exited | Yes | Own account and historical financial information only |
| Pending | No | No access until activation |
| User without a Member record | No | No access under the membership-only account policy |

Important implementation principle:

- Keep authentication separate from authorization.
- Do not impose a blanket active-member restriction in `Api::BaseController`, because suspended and exited members must retain access to their own historical information.
- Enforce membership status and role permissions at the relevant operation or endpoint.
- Target: Apply the same login eligibility rules to browser and API login. API login has been implemented and tested; browser login parity has not yet been verified.

#### B. Agreed session-security policy

- A session expires after **30 days of inactivity**.
- Every successful authenticated request refreshes the inactivity expiry.
- Expired sessions must no longer authenticate requests.
- Logout immediately invalidates the server-side session.
- A user whose session expires must log in again.
- The database session expiry must be authoritative; cookie expiry must be consistent with the policy.
- Session expiry and refresh behavior must be tested using controlled time rather than waiting in real time.

#### C. Audit findings and remediation checklist

**Priority 1 — Authentication and authorization**

- [x] Enforce the approved membership eligibility policy in API login.
- [x] Enforce the same policy in browser login.
- [x] Add tests for active, suspended, exited, pending and user-without-member login attempts.
- [ ] Protect leadership current-office and appointment-history read endpoints so only active members can view them.
- [ ] Preserve the existing rule that only an active Chairperson can appoint leaders.
- [ ] Test that suspended, exited and unaffiliated users cannot access group-level leadership information.
- [ ] Review every future protected API endpoint for operation-specific authorization.

**Priority 2 — Session lifecycle**

- [ ] Add a database expiry field to sessions.
- [ ] Set a 30-day inactivity expiry when a session is created.
- [ ] Refresh expiry after each successful authenticated request.
- [ ] Reject and invalidate expired sessions.
- [ ] Ensure logout safely invalidates the current session.
- [ ] Update session test helpers and add expiry, refresh and logout regression tests.

**Priority 3 — CSRF and cookie security**

- [ ] Implement and test CSRF protection for cookie-authenticated, state-changing API requests.
- [ ] Confirm the strategy works with the planned React frontend and Rails API deployment topology.
- [ ] Review SameSite behavior and explicitly configure secure cookie attributes for production.
- [ ] Confirm that cookie-authenticated requests cannot be performed


## 10. Git and milestone workflow

- Continue on `feature/chairman-application-approval` until the financial module is ready.
- Do not create a pull request prematurely; the owner chose to open one after the financial module is complete.
- After each coherent milestone:
  1. Run the relevant tests.
  2. Inspect `git status` and review staged files.
  3. Commit with a descriptive message.
  4. Push the feature branch.
  5. Update this document's implementation status, test results, commit history and exact next task.
- Do not commit generated or unrelated files accidentally.
- Keep `db/structure.sql` included when migrations change the database schema.
- Never state that a push or deployment succeeded without confirmation from command output.

---

## 11. Conversation handover template

Use this short template when a conversation is nearing its limit:

```text
KAVUUS HANDOVER
Date:
Repository:
Branch:
Latest confirmed commit:
Working tree:
Current milestone:
What was completed in this conversation:
Files changed:
Tests run and exact results:
Outstanding issue/blocker:
Exact next command or code change:
What the owner should paste/share next:
Frontend learning activity to resume:
```

At every new conversation, first read this `PROJECT_CONTEXT.md`, then compare it with the actual repository state (`git status`, current branch, latest commit and relevant files). The repository is the authority for code; this document is the continuity record for requirements, decisions and progress. If they disagree, inspect the code and update this document rather than assuming either is correct.

---

## 12. Initial verification checklist

When the owner next has both repositories available, verify:

- [ ] `kavuus-api`: current branch and `git status`.
- [ ] `kavuus-api`: latest commit and remote tracking status.
- [ ] `kavuus-api`: `config/routes.rb` matches the endpoint list above.
- [ ] `kavuus-api`: current models and migrations match the database summary.
- [ ] `kavuus-api`: `db/structure.sql` is current.
- [ ] `kavuus-group`: inspect actual HTML pages and CSS.
- [ ] `kavuus-group`: inspect JavaScript files and identify implemented event/DOM/form behavior.
- [ ] `kavuus-group`: identify responsive layout status.
- [ ] `kavuus-group`: identify any API integration already implemented.
- [ ] Update the frontend feature table from direct code inspection.
- [ ] Reconcile the earlier KSh 100-by-10th rule with the later 5th/6th monthly late-fine policy.
## Current Development Progress — Credit Ledger

Continue the Kavuus API project using the latest PROJECT_CONTEXT.md.

We were implementing the member credit ledger. First inspect the actual repository and compare it with the progress documented in PROJECT_CONTEXT.md.

Our immediate task is to finish PaymentAllocation validation so normal payments and credit debits cannot collectively overpay fines or monthly contributions.

Continue from the recorded checkpoint. Do not restart completed work, assume unverified changes succeeded, or jump ahead. Guide me one small step at a time and wait for me to share the result before proceeding.

I want to understand the code, not merely copy it. Preserve my goal of becoming an independent frontend developer while helping me build Kavuus.

---

# 13. Latest Verified Development Checkpoint — 5 December 2026

**This section supersedes earlier progress and test-status statements where they conflict.**

## Current milestone: Payment distributions and automatic allocation

### Completed implementation

The payment workflow has been extended to support one member paying for multiple recipients.

The implementation includes:

- `PaymentDistribution` records each recipient and their share of a payment.
- A payment cannot contain duplicate recipients.
- Distribution totals must equal the declared payment amount before verification.
- Actual received amounts are recorded separately.
- A payment is rejected if the actual amount differs from the declared amount.
- Verified payments are automatically allocated to each recipient.
- Allocation priority is oldest outstanding fines first, followed by oldest monthly contributions.
- Remaining money after obligations are cleared is recorded as member credit.
- `PaymentAllocation` connects allocations to their payment distributions and obligations.
- `MemberCreditTransaction` maintains the member credit ledger.
- Payment review and allocation are transactional. A failure during allocation must roll back the entire review.

### Database migration status

All five new migrations were successfully applied to the development database on 5 December 2026.

1. `20261203140635_create_member_credit_transactions`
2. `20261204074201_create_payment_distributions`
3. `20261204101624_add_received_amount_to_payments`
4. `20261204103045_add_payment_distribution_to_payment_allocations`
5. `20261204110749_add_review_details_to_payments`

All 18 migrations were confirmed as `up` by `bin/rails db:migrate:status`.

The first migration initially failed because its explicit index name exceeded PostgreSQL's 63-character limit. The name was shortened to `idx_unique_payment_credit_member`, after which all migrations completed successfully.

`db/structure.sql` was updated by the migrations and is modified in Git.

## Test results

### Financial test suite

Command:

```bash
bin/rails test \
  test/models/payment_test.rb \
  test/models/payment_distribution_test.rb \
  test/models/payment_allocation_test.rb \
  test/models/member_credit_transaction_test.rb \
  test/models/monthly_contribution_test.rb \
  test/services/fine_assessment_service_test.rb
```

Latest confirmed result:

```text
56 runs, 121 assertions, 0 failures, 0 errors, 0 skips
```

### Full application test suite

Command:

```bash
bin/rails test
```

Latest confirmed result:

```text
97 runs, 246 assertions, 5 failures, 0 errors, 0 skips
```

All five failures are in `PasswordsControllerTest`. They concern existing browser password-reset tests that expect flash messages but receive rendered form labels such as "Email address" and "New password".

**Decision:** Defer these password-reset web-controller failures for now because the current development priority is the Kavuus API. Do not modify the password controller merely to make the full suite green. Revisit these failures when the browser authentication workflow is addressed.

The six financial test files pass independently. The full application suite is therefore not completely green.

## Test fixes completed during this milestone

- Changed `PaymentDistribution` deletion protection from the problematic `around_destroy` callback approach to a dedicated `before_destroy` callback.
- Added a rollback test that simulates a credit-recording failure and checks that payment verification and allocations are rolled back.
- Corrected the rollback test to use `reviewed_by_id`, the actual reviewer foreign-key column.
- Corrected the fine-assessment test payment amount to KSh 2,100 so it clears the existing KSh 100 fine and the KSh 2,000 contribution.
- Removed the unsupported `minitest/mock` require after it caused a `LoadError`. The rollback test temporarily replaces and restores the `MemberCreditTransaction.create!` method.

## Current Git position

Last confirmed branch:

```text
feature/chairman-application-approval
```

Last previously confirmed pushed commit:

```text
0d80307 Add automatic fine assessment service
```

The working tree was confirmed to contain modified and untracked files before the latest test fixes. These included:

- `app/models/fine.rb`
- `app/models/member.rb`
- `app/models/monthly_contribution.rb`
- `app/models/payment.rb`
- `app/models/payment_allocation.rb`
- `app/models/payment_distribution.rb` (new)
- `app/models/member_credit_transaction.rb` (new)
- `app/services/payment_allocation_service.rb` (new)
- Five new migrations
- New financial fixtures and tests
- `db/structure.sql`
- `PROJECT_CONTEXT.md`

The payment, fine-assessment and rollback test files were subsequently edited. **Run `git status` again to establish the exact current working tree.**

No commit or push has been confirmed for this milestone. Nothing should be staged, committed or pushed without the owner's explicit authorization.

## Next steps

1. Review the current `git status` and branch.
2. Review the complete diff, especially the financial models, allocation service, migrations and tests.
3. Continue reviewing `PaymentAllocation` validation to ensure ordinary payment allocations and member-credit debits cannot collectively overpay an obligation.
4. Review credit-ledger immutability, duplicate debit protection and concurrency safety.
5. Run the financial tests again after any further changes.
6. Decide when this coherent milestone is ready for staging and committing.
7. Obtain the owner's authorization before committing and pushing.
8. Update this document with the confirmed commit and push details.

## Important deferred work

- Password-reset browser-controller test failures: five known failures, deferred.
- Monthly contribution generation and automatic application of available member credit.
- Complete remaining role and permission integrations, including authorized payment verification.
- Payment submission and review API endpoints.
- Member credit balance and transaction API endpoints.
- Dispatch and repayment workflows.
- Frontend migration to React and integration with the Rails API.

## Handover instructions

Continue from the latest verified repository state, not from outdated status statements in earlier sections.

The owner is working in VS Code under:

```text
~/repos/kavuus-api
```

Use small steps, explain important technical decisions and wait for command output before assuming success. Preserve the owner's goal of learning frontend development independently while building the Kavuus product.

Do not run migrations, stage files, commit or push without explicit authorization.



---

# 14. Latest Verified Checkpoint — 5 December 2026

**This section supersedes earlier implementation, test and Git status statements where they conflict.**

## Completed financial workflow

The following components have been implemented:

- `Payment`: controlled payment review, actual amount recording, rejection of amount mismatches and protection against modification after review.
- `PaymentDistribution`: records payment shares for individual recipients and prevents duplicate recipients within one payment.
- `PaymentAllocation`: connects verified payments and distributions to fines or monthly contributions.
- `PaymentAllocationService`: automatically allocates funds to the oldest outstanding fines first, then oldest monthly contributions, and finally records excess as member credit.
- `MemberCreditTransaction`: maintains an auditable credit/debit ledger.
- `MemberCreditDebitService`: handles credit deductions against fines or contributions.
- `FineAssessmentService`: assesses contribution late-payment fines.
- Concurrency protection and transaction rollback tests have been added.

## Database

The following five migrations have been successfully applied:

1. `20261203140635_create_member_credit_transactions`
2. `20261204074201_create_payment_distributions`
3. `20261204101624_add_received_amount_to_payments`
4. `20261204103045_add_payment_distribution_to_payment_allocations`
5. `20261204110749_add_review_details_to_payments`

All 18 migrations were previously confirmed as `up`.

`db/structure.sql` is the authoritative database schema dump.

## Latest verified financial tests

The following command was executed successfully:

```bash
bin/rails test \
  test/models/payment_test.rb \
  test/models/payment_distribution_test.rb \
  test/models/payment_allocation_test.rb \
  test/models/member_credit_transaction_test.rb \
  test/models/monthly_contribution_test.rb \
  test/services/fine_assessment_service_test.rb \
  test/services/member_credit_debit_service_test.rb \
  test/services/member_credit_concurrency_test.rb
```

Result:

```text
69 runs, 165 assertions, 0 failures, 0 errors, 0 skips
```

The previously failing test concerning combined payment allocations and member-credit debits was corrected.

The dedicated concurrency tests also pass.

**Important:** This confirms the focused financial suite, not the entire application test suite. The five previously reported password-reset controller test failures remain deferred until browser authentication work resumes.

## Latest Git status

Repository:

```text
~/repos/kavuus-api
```

Branch:

```text
feature/chairman-application-approval
```

The branch was confirmed up to date with:

```text
origin/feature/chairman-application-approval
```

Latest `git diff --check` completed without reporting errors.

The working tree contains:

- 10 modified tracked files.
- 17 untracked files.
- No staged changes.

The tracked-file diff summary was:

```text
10 files changed, 861 insertions(+), 141 deletions(-)
```

This summary excludes untracked files.

No commit or push has been made for this milestone. Do not stage, commit or push without the owner's explicit approval.

## Outstanding review items

1. Review the complete financial implementation before committing.
2. Inspect `PaymentAllocation` validation, especially unsupported polymorphic obligation types and validation ordering.
3. Confirm that ordinary payment allocations and member-credit debits cannot collectively exceed an obligation's balance.
4. Review ledger immutability and duplicate debit protection.
5. Consider whether the concurrency tests adequately cover all relevant race conditions.
6. Review all new migrations, fixtures and tests.
7. Run the focused financial suite again if further code changes are made.
8. Review the full application test suite when appropriate.
9. Obtain approval before staging, committing or pushing.

## Next development step

Continue reviewing `PaymentAllocation` validation.

Pay particular attention to the order of these validations:

- `allocation_must_not_exceed_obligation`
- `allocatable_type_must_be_supported`

The obligation-balance validation currently assumes that the polymorphic target supports payment allocations and member-credit transactions. An unsupported target could therefore raise a `NoMethodError` before the supported-type validation reports a normal validation error.

Investigate and test this behavior before changing the code.

## Handover instructions

Continue in small steps. Explain the purpose of each change, wait for terminal output, and do not assume a command succeeded without confirmation.

Preserve the owner's goal of becoming independent in HTML, CSS and vanilla JavaScript. Backend development must not permanently displace frontend learning.

Do not run migrations, stage files, commit or push without explicit authorization.


## 15. Latest Verified Checkpoint — 5 December 2026

**This section supersedes earlier progress and test-status statements where they conflict.**

### Financial workflow safeguards completed

The following protections have been implemented:

1. Persisted member credit transactions cannot be updated or deleted through the model.
2. Credit cannot exceed the recipient's original payment distribution.
3. Credit validation accounts for ordinary payment allocations and other credit entries.
4. Payment allocations cannot be modified or deleted through the model.
5. Allocations must belong to the correct payment distribution recipient.
6. Ordinary payment allocations and credit debits cannot collectively exceed an obligation.
7. Payment distributions can only be added, changed or deleted while the payment is pending.
8. Payments are reviewed through the controlled `review!` workflow.
9. Payment amount mismatches result in rejection.
10. Payment allocation prioritizes outstanding fines, then monthly contributions, and finally member credit.

### Concurrency protection

Concurrency tests cover:

1. Two simultaneous credit debits competing for the same available credit.
2. A payment allocation and credit debit competing for the same contribution.
3. Two simultaneous payments competing to pay the same contribution.

A deadlock was encountered when concurrent payment reviews attempted to acquire locks involving the same member.

The payment review workflow was updated to lock the relevant recipient and reviewer member records in ascending ID order before updating review details.

The concurrency tests now pass.

### Latest focused financial test results

Latest confirmed command:

`bin/rails test test/models/payment_test.rb test/models/payment_distribution_test.rb test/models/payment_allocation_test.rb test/models/member_credit_transaction_test.rb test/models/monthly_contribution_test.rb test/services/fine_assessment_service_test.rb test/services/member_credit_debit_service_test.rb test/services/member_credit_concurrency_test.rb`

Latest confirmed result:

`76 runs, 194 assertions, 0 failures, 0 errors, 0 skips`

### Git status and handover

- No files have been staged.
- No commit or push has been made.
- `git diff --check` reported no errors.
- Next task: review `PaymentAllocation` validation, especially unsupported polymorphic targets and validation ordering.
- Continue in small steps and preserve frontend learning in HTML, CSS and vanilla JavaScript.
- Do not run migrations, stage, commit or push without explicit authorization.

## Latest Financial Module Milestone — 5 December 2026

### Implemented

- Member credit transaction ledger.
- Payment distributions, allowing one payment to be distributed among recipients.
- Payment review and verification workflow, including rejection when the received amount differs from the declared amount.
- Payment allocation service.
- Allocation priority: oldest outstanding fines first, oldest monthly contributions second, and remaining funds to member credit only after all obligations are cleared.
- Member credit debit service.
- Transactional payment review and allocation rollback protection.
- Row locking and concurrency safeguards for financial operations.
- Tests covering fine-first allocation, oldest-fine priority, duplicate processing, credit transactions, debit concurrency and payment review rollback.

### Latest targeted financial test results

Command:

`bin/rails test test/models/payment_test.rb test/models/payment_distribution_test.rb test/models/payment_allocation_test.rb test/models/member_credit_transaction_test.rb test/models/monthly_contribution_test.rb test/services/fine_assessment_service_test.rb test/services/member_credit_debit_service_test.rb test/services/member_credit_concurrency_test.rb`

Result:

`78 runs, 207 assertions, 0 failures, 0 errors, 0 skips`

### Full test suite

Command:

`bin/rails test`

Result:

`119 runs, 332 assertions, 5 failures, 0 errors, 0 skips`

All five failures occurred in `PasswordsControllerTest`. They involve expected password-reset flash messages versus actual form-label text. These are HTML/password-controller test failures and have not been investigated or resolved. Do not claim the complete test suite passes.

### Latest Git checkpoint

- Repository: `Pmusyimi42/kavuus-api`
- Branch: `feature/chairman-application-approval`
- Latest confirmed commit: `4a83580`
- Commit message: `Implement membership application review workflow`
- Push to `origin/feature/chairman-application-approval`: successful.
- No pull request created.
- Leadership Management API implementation is currently uncommitted.
- `PROJECT_CONTEXT.md` is also being updated for this milestone.

### Completed milestone: Leadership Management API

Implemented and tested:

- `GET /api/leadership` — view current leadership.
- `POST /api/leadership/appointments` — appoint or replace an office holder.
- `GET /api/leadership/appointments/history` — view current and former office holders.

The API enforces active Chairperson-only appointment management.

Other safeguards:
- Only active members can receive appointments.
- A member cannot hold multiple active leadership positions.
- Replacing an office holder preserves the previous appointment as history.
- Former Chairpersons cannot appoint leaders.
- Invalid positions and nonexistent members are rejected.

Focused leadership test results:
- 34 runs
- 85 assertions
- 0 failures
- 0 errors
- 0 skips


# Kavuus Governance and Authorization

## 1. Fixed Leadership Structure

Kavuus uses a fixed leadership structure with predefined responsibilities and permissions.

The five system roles are:

1. Chairperson
2. Vice Chairperson
3. Treasurer
4. Secretary
5. Ordinary Member

Roles and their permissions are defined by the application. Users cannot create custom roles or freely modify role permissions.

## 2. Role Responsibilities

### Chairperson
- Provides overall group leadership.
- Oversees group administration.
- Leads official meetings.
- Manages leadership assignments.
- Views group membership and financial records.
- Publishes group announcements.
- Exercises authorized administrative permissions.

### Vice Chairperson
- Assists the Chairperson.
- Provides deputy leadership.
- Assumes delegated responsibilities when necessary.
- Views group membership and financial records.
- Assists with meetings.
- Publishes group announcements.

### Treasurer
- Manages financial records.
- Records contributions.
- Manages fines.
- Oversees financial administration.
- Views group membership.

### Secretary
- Maintains membership and administrative records.
- Maintains meeting records and minutes.
- Manages official group communications.
- Publishes group announcements.
- Views group membership.

### Ordinary Member
- Views personal account information.
- Has limited access to group membership information.
- Participates in group activities and meetings.
- Makes contributions and fulfils group obligations.

## 3. Approved Permission Matrix
| Permission | Chairperson | Vice Chairperson | Treasurer | Secretary | Member |
|---|---|---|---|---|---|
| View personal account | Yes | Yes | Yes | Yes | Yes |
| View group membership | Yes | Yes | Yes | Yes | Limited |
| View pending applications | Yes | Yes | No | No | No |
| Approve/reject applications | Yes | Yes | No | No | No |
| Manage financial records | View | View | Manage | No | Own records |
| Record contributions | View | View | Yes | No | No |
| Manage fines | View | View | Yes | No | No |
| Manage meetings | Lead | Assist | No | Record | Participate |
| Publish announcements | Yes | Yes | No | Yes | No |
| Manage leadership assignments | Yes | No | No | No | No |

## 4. Membership Application Approval


- Only an active Chairperson or active Vice Chairperson may review pending membership applications.
- Either authorized office-holder may independently approve or reject an application.
- No countersignature is required from the other office-holder.
- The backend must verify the reviewer's active membership and current leadership appointment.
- Every decision must record the reviewer and review timestamp.
- An application can only be reviewed once.
- Unauthorized users must be rejected by the Rails API.

## 5. Leadership Assignments

- Leadership positions are fixed.
- Leadership assignments can change when members are elected or appointed.
- Changing the person holding a position must not change that position's predefined permissions.
- Leadership appointment history must be retained for accountability.
- The Chairperson has permission to manage leadership assignments.

## 6. Authorization Design Principles

- Rails is responsible for enforcing authentication and authorization.
- React must never be treated as the authority for access control.
- Restricted operations must be checked on the backend.
- Users must not gain permissions by manipulating frontend requests.
- Financial operations must maintain appropriate accountability and audit trails.
- Role definitions and permission mappings should be centralized rather than scattered across controllers.

## 7. Implementation Status

Status: Governance structure and proposed permission matrix approved.

Implementation: Pending.

The next development task is to inspect the existing models and determine how roles, membership associations and leadership assignments should be implemented without disrupting existing functionality.
### Remaining backend and frontend work

- Establish fixed leadership roles and predefined permissions.
- Implement leadership assignments and appointment history.
- Implement authorization for protected API operations.
- Complete authentication integration between React and Rails.
- Implement remaining financial API endpoints.
- Integrate React with the Rails API.
- Resolve the five known PasswordsControllerTest failures.
- Complete security review and deployment configuration.

## API Architecture Investigation — 7 December 2026

### Routes

The application currently exposes two business API endpoints:

- POST /api/membership_applications
- POST /api/membership_activations

Browser authentication routes:

- SessionsController
- PasswordsController

Infrastructure routes include Rails health checks, Action Mailbox and Active Storage.

### Authentication findings

- Authentication concern implements database-backed Rails sessions.
- Session identification uses a signed, HTTP-only cookie.
- ApplicationController inherits from ActionController::Base.
- Public API controllers inherit directly from ActionController::API.
- Existing API controllers do not automatically include the Authentication concern.

### Frontend architecture decision

React + Rails API + PostgreSQL.

Cookie-based authentication is being investigated for React integration.
No new authentication mechanism has been implemented.

### Next task

Inspect existing models, associations and services to establish the role-assignment and authorization architecture before implementation.


# Development Update — 7 December 2026

## Leadership Appointment Implementation

The fixed leadership structure has been implemented at the model and service level.

### Approved roles

1. Chairperson
2. Vice Chairperson
3. Treasurer
4. Secretary
5. Ordinary Member

Ordinary Member is the default role for active members who do not hold a leadership office. It does not require a leadership appointment record.

### Database implementation

Created the `leadership_appointments` table with:

- Member foreign key.
- Position.
- Start date.
- End date.
- Timestamps.
- Database check constraint restricting positions to the four leadership offices.
- Database check constraint preventing end dates before start dates.
- Partial unique index allowing only one active holder per position.
- Partial unique index preventing one member from holding multiple active positions.

Migration:
`20261207065500_create_leadership_appointments.rb`

Schema format: `db/structure.sql`.

### LeadershipAppointment model

File: `app/models/leadership_appointment.rb`

Implemented:

- Validation of leadership positions.
- Only active members can receive appointments.
- Automatic appointment start date.
- One active appointment per member.
- One active holder per position.
- Immutable appointment details.
- Ended appointments cannot be reopened.
- Appointment end date cannot precede start date.

Tests:
`test/models/leadership_appointment_test.rb`

Result: 10 runs, 29 assertions, 0 failures, 0 errors.

### LeadershipAppointmentService

File: `app/services/leadership_appointment_service.rb`

Implemented:

- Chairperson authorization.
- Active appointee validation.
- Prevention of multiple active leadership positions.
- Replacement of an existing office holder.
- Preservation of appointment history.
- Transactional appointment changes.
- Locking of relevant member records.
- Invalid position rejection.

Tests:
`test/services/leadership_appointment_service_test.rb`

Result: 8 runs, 13 assertions, 0 failures, 0 errors.

### Automatic appointment closure

Updated `app/models/member.rb`.

When an active member changes status to suspended or exited:

- All their active leadership appointments are automatically ended.
- Historical appointment records are preserved.
- The member status change and appointment closure happen in the same transaction.
- Reactivation does not reopen previous appointments.

Tests:
`test/models/member_test.rb`

Result: 5 runs, 7 assertions, 0 failures, 0 errors.

### Combined leadership test result

Command:

`bin/rails test test/models/leadership_appointment_test.rb test/services/leadership_appointment_service_test.rb test/models/member_test.rb`

Result:

- 23 runs
- 49 assertions
- 0 failures
- 0 errors
- 0 skips

## Governance rules reaffirmed

- Only the active Chairperson can manage leadership assignments.
- Only an active Chairperson or active Vice Chairperson can independently view, approve or reject membership applications.
- Either authorized office-holder can review an application without the other's countersignature.
- Leadership positions remain fixed; office holders can change.
- Previous appointments must remain available as historical records.
- Ordinary members do not need appointment records.
- Rails enforces authorization; React is not trusted to enforce permissions.

## Current implementation status

Completed:

- Leadership appointment database migration.
- LeadershipAppointment model.
- LeadershipAppointmentService.
- Automatic appointment closure on suspension and exit.
- Leadership appointment tests.
- Rails cookie-based session authentication, including API session creation and deletion.
- Membership application submission API.
- Membership activation API with token digest storage and 24-hour expiry.
- Membership application reviewer fields: `reviewed_by_id` and `reviewed_at`.
- Centralized membership application review authorization in `Member#can_review_membership_applications?`.
- MembershipApplication approval and rejection methods.
- MembershipApplicationReviewService.
- Authenticated membership application review listing and decision endpoints.
- Controller integration tests for authorized and unauthorized reviewers, approval, rejection and error cases.

### Latest membership application test results

| Test area | Runs | Assertions | Failures |
|---|---:|---:|---:|
| Review controller | 16 | 43 | 0 |
| Review service | 13 | 41 | 0 |
| Membership application model | 17 | 38 | 0 |
| Application submission controller | 6 | 25 | 0 |
| Activation controller | 5 | 17 | 0 |
| **Total** | **57** | **164** | **0** |

The broader test suite last reported:

- 180 runs
- 531 assertions
- 5 failures
- 0 errors

All five failures were in PasswordsControllerTest and involved password-reset page text. Do not describe the full suite as passing.


## Remaining work

- Complete the API endpoint inventory and distinguish API endpoints from generated HTML/browser routes.
- Review authentication and authorization across existing API endpoints.
- Implement remaining governance permissions for Treasurer and Secretary.
- Continue with the remaining financial API endpoints and payment verification authorization.
- Build the React leadership management interface.
- Continue React/Vite frontend migration and API integration.
- Review security requirements for cookie-based authentication, CSRF and CORS before frontend integration.
- Investigate and resolve the five known password-controller test failures.


## Exact next task

Complete the API endpoint inventory.

Run:

`bin/rails routes`

Inspect `config/routes.rb` and the corresponding controllers.

Classify the routes into:
- API endpoints.
- Generated HTML/browser routes.
- Authentication and session routes.

Identify which endpoints already enforce authentication and authorization, and document any gaps.

Do not implement new features until the inventory is understood.

Continue working in small steps, inspecting existing code before making changes. Explain the implementation so the developer continues learning.
## Dispatch System Implementation Progress

### Completed: Cycle Model

Implementation date: 16 December 2026.

- Created the `Cycle` model.
- Created and successfully executed the `create_cycles` migration.
- Added the `cycles` table to the development database.
- Updated `db/structure.sql`, which is the authoritative database schema.
- Cycle numbering starts at 1 and must be positive and unique.
- Cycle dates are calculated from the original 6 May 2026 dispatch anchor.
- Each cycle covers four calendar months.
- The contribution period ends one day before the scheduled dispatch.
- PostgreSQL check constraints enforce the official cycle calendar.
- Unique indexes prevent duplicate cycle numbers and dispatch dates.
- Cycle model validations enforce the official schedule.

### Cycle Generation Service

- Implemented `CycleGenerationService` in `app/services/cycle_generation_service.rb`.
- The service automatically generates the next cycle based on the latest existing cycle number.
- The first generated cycle is cycle 1, anchored to the official dispatch date of 6 May 2026.
- Subsequent cycles follow the four-calendar-month schedule.
- Contribution start and end dates are calculated automatically.
- PostgreSQL transaction-level advisory locking (`pg_advisory_xact_lock`) serializes concurrent cycle-generation requests.
- Database unique indexes on cycle number and dispatch date provide additional integrity protection.
- Added service tests in `test/services/cycle_generation_service_test.rb`.
- Added concurrency tests in `test/services/cycle_generation_concurrency_test.rb`, using separate database connections.
- Verified that two simultaneous service calls create successive cycles without duplicate cycle numbers or dispatch dates.

**Latest test result after cycle generation implementation:**
- 241 tests
- 720 assertions
- 0 failures
- 0 errors
- 0 skips

### Testing Results

Cycle-specific tests:
- 10 tests
- 29 assertions
- 0 failures
- 0 errors

Full application regression tests:
- 236 tests
- 701 assertions
- 0 failures
- 0 errors
- 0 skips

### Git Status

- Branch: `feature/chairman-application-approval`
- Latest commit: `77f9788`
- Commit message: `Implement cycle model and database constraints`
- The commit is locally committed but has not yet been confirmed pushed to GitHub.

### Next Development Tasks

1. Integrate cycle generation into the appropriate application workflow.
2. Implement RotationSchedule.
3. Implement RotationEntry.
4. Implement Dispatch.
5. Implement GroupFundTransaction.
6. Reconcile the two historical dispatches against actual financial records.
7. Build integration tests for the complete dispatch and group-fund workflow.

### Outstanding Business Decisions

- The policy for a member exiting after receiving a dispatch but before completion of the first rotation round remains unresolved.
- Historical recipients, actual payment dates and closing reserves must be reconciled before importing the first two dispatches.
- The third dispatch is scheduled for 6 January 2027.
# Project Update — 18 December 2026

## PR #11 Merged — Core Kavuus API and Financial Workflows

**Repository:** `Pmusyimi42/kavuus-api`  
**Pull Request:** [#11 — Implement core Kavuus API features and financial workflows](https://github.com/Pmusyimi42/kavuus-api/pull/11)  
**Status:** Merged into `main`  
**Merge commit:** `7b3fe3b8361fb9734f6df84398bd9e45f50c4e1d`

### Git status after merge

- Current branch: `main`
- Local `main` was fast-forwarded to the merged commit.
- Local branch is synchronized with `origin/main`.
- Verified status: `## main...origin/main`
- Working tree was clean.

### CI verification

All three GitHub Actions checks passed:

- `scan_ruby`
- `lint`
- `test`

CI run: `49864673850` (run #12).

### Functionality included in the merged implementation

The merged PR establishes the following backend functionality:

- API session authentication and CSRF protection.
- Membership application submission, review and activation.
- Leadership appointment management.
- Monthly contributions and fines.
- Payment receipt and verification workflows.
- Payment allocation to outstanding obligations.
- Member credit ledger and credit debits.
- Four-month financial cycle model.
- Cycle generation service with PostgreSQL advisory locking and concurrency safeguards.
- Automated tests covering models, services, controllers and financial workflows.

### Development environment update

- Ruby: **3.3.14** — updated from 3.3.8 to resolve CI compatibility issues.
- Rails: 8.1.4.
- PostgreSQL: 18.6.
- Node.js: 24.22.1.

### Development baseline

The merged `main` branch is now the baseline for subsequent Kavuus API development.

Historical checkpoints describing the feature branch as unmerged or the earlier Git status as current are superseded by this update. They remain in the document as historical records.

Before starting the next implementation, inspect the current code and outstanding requirements so that the next feature builds on the merged implementation rather than duplicating existing functionality.

# Kavuus Group – Dispatch Rotation and Financial Records

## 1. Objective

Implement a dispatch rotation and group-fund management system that supports Kavuus Group's four-month contribution cycles and KSh80,000 member dispatches.

The dispatch is a repayable advance, not a gift. The system must maintain accurate member obligations, group funds, dispatch records and reserve balances without duplicating financial liabilities or bypassing the existing payment allocation workflow.

## 2. Rotation rules

### 2.1 Rotation rounds

- A rotation round includes every active member who is eligible when the round is prepared.
- Outstanding contribution arrears do not automatically disqualify an active member.
- The participant list is frozen when the round officially starts.
- New members joining after the round starts participate in the next round.
- Every participant receives one KSh80,000 dispatch before the round is considered complete.
- A new round can begin after the previous round is complete.

### 2.2 Rotation order

- Members agree on the order before the round starts.
- Each participant receives a recorded position.
- The active Chairperson or active Vice Chairperson can independently authorize the round's start.
- Starting the round freezes its participants and order.
- Ordinary changes are prohibited after the round starts.
- Any exceptional authorized change must preserve the original order, record the reason and identify the authorizing person.

### 2.3 Rotation completion

A participant's turn is complete only when they have received the full KSh80,000.

A rotation round is complete only when every participant has received the full KSh80,000.

A delayed or partially paid dispatch does not automatically prevent the group from paying the next participant if sufficient funds are available.

## 3. Dispatch management

The Treasurer records a dispatch after confirming that money has actually been transferred or paid.

Each dispatch must record:

- Recipient.
- Rotation round and participant position.
- Associated cycle.
- Agreed dispatch amount.
- Date of each actual payment.
- Payment method.
- Transaction reference.
- Treasurer who recorded it.
- Total paid and outstanding amount.
- Completion status.

### Instalments

A dispatch may be paid in multiple instalments.

For example:

| Instalment | Amount |
|---|---:|
| First payment | KSh50,000 |
| Second payment | KSh30,000 |
| Total dispatch | KSh80,000 |

Each instalment is independently recorded and linked to the same dispatch.

A dispatch cannot be marked complete before the full KSh80,000 is paid.

The next participant may receive a dispatch while an earlier dispatch is incomplete, provided sufficient group funds are available.

## 4. Member financial obligations

The existing MonthlyContribution records remain the actual monthly obligations.

The dispatch recipient also receives a separate rotation commitment tracking record.

This tracking record must not create a second debt or duplicate monthly contributions.

It tracks the recipient's remaining commitment for the rotation round and reconciles against the actual monthly contributions settled.

When a member exits after receiving a dispatch:

- Their outstanding agreed obligations remain payable.
- They may continue paying the normal KSh2,000 monthly contribution.
- They may voluntarily settle the entire remaining balance.
- Exit does not automatically accelerate repayment.
- Their historical records and outstanding balance remain accessible.
- They retain the ability to submit payments towards outstanding obligations.

## 5. Group-fund accounting

The group-fund ledger must distinguish money received, money available for expenditure, member-credit liabilities, dispatch expenditure and reserves.

### 5.1 Eligible group income

- Monthly contributions successfully settled and allocated.
- Fines actually collected and allocated.

Unverified payments and merely assessed fines do not count as collected income.

### 5.2 Member credit

Member credit remains separate from ordinary group income until it is applied to an obligation.

When a member uses credit to settle a contribution or fine:

- The member-credit liability is reduced.
- The corresponding amount is recognized as group income.
- No second cash receipt is recorded.

This distinction prevents double-counting.

### 5.3 Dispatch availability

- A dispatch must not exceed the group's available funds.
- Only verified and properly recognized funds can be considered.
- Member-credit balances cannot automatically be treated as available dispatch funds.
- The system must not permit a negative available dispatch balance.
- Every actual dispatch payment must have a corresponding financial record.

## 6. Group reserve

The reserve is based on collections exceeding the KSh80,000 dispatch amount in a cycle.

However, reserve recognition is conditional on the completion of the entire rotation round.

Rules:

1. Surplus collections remain available for outstanding dispatch obligations while the rotation round is incomplete.
2. No reserve is recognized while any participant has not received their full KSh80,000.
3. Once every participant in the round has received the full dispatch, eligible accumulated surplus can be transferred into the reserve.
4. The reserve carries forward between cycles and rotation rounds.
5. The reserve does not automatically finance a new dispatch.
6. The reserve may finance a dispatch shortfall only through an explicitly authorized withdrawal.

### Reserve withdrawals

- The active Chairperson or active Vice Chairperson may independently authorize a withdrawal.
- The Treasurer records the withdrawal.
- The record includes amount, date, purpose, authorization and supporting reference.
- Every addition and withdrawal must be auditable.

## 7. Proposed domain model

The following models are proposed. They are not existing models.

### RotationSchedule

Represents one rotation round.

Suggested attributes:

- status: preparing, active, completed.
- started_at.
- completed_at.
- started_by.
- completed_by, where applicable.

### RotationEntry

Represents one member's place in a rotation round.

Suggested attributes:

- rotation_schedule_id.
- member_id.
- position.
- eligibility status at round creation.
- recorded_at.

Each member should appear only once in a round, and each position should be unique within that round.

### Dispatch

Represents the KSh80,000 advance owed to a particular rotation participant.

Suggested attributes:

- rotation_entry_id.
- cycle_id.
- member_id.
- amount_due.
- status.
- completed_at.

### DispatchPayment

Represents an individual actual transfer towards a dispatch.

Suggested attributes:

- dispatch_id.
- amount.
- paid_on.
- payment_method.
- transaction_reference.
- recorded_by.

This allows multiple instalments without overwriting previous payments.

### RotationCommitment

Tracks the recipient's outstanding commitment for their rotation round.

Suggested attributes:

- rotation_entry_id.
- original_amount.
- settled_amount.
- outstanding_amount.
- status.

It is a tracking record, not a second financial obligation.

Its reconciliation must use existing MonthlyContribution settlement information, including settlements made using member credit.

### GroupFundTransaction

Represents movements affecting group-fund accounting.

Suggested attributes:

- transaction_type.
- amount.
- transaction_date.
- cycle_id.
- rotation_schedule_id, where applicable.
- source_reference.
- recorded_by.
- description.

Transaction types should distinguish income recognition, dispatch expenditure, reserve transfers and reserve withdrawals.

Reserve transfers should be recorded as internal fund movements, not new income.

## 8. Service boundaries

Proposed services:

- RotationScheduleService: prepares, validates and starts rotation rounds.
- DispatchRecordingService: records actual dispatch payments and instalments.
- RotationCommitmentService: reconciles commitments with existing contribution settlements.
- GroupFundPostingService: records eligible group income and financial movements.
- ReserveManagementService: recognizes eligible surplus and manages authorized reserve withdrawals.

Existing PaymentAllocationService remains responsible for allocating verified payments to fines, contributions and member credit.

The new workflow must integrate with that service rather than bypass it.

## 9. Authorization

| Action | Authorized person |
|---|---|
| Start a rotation round | Active Chairperson or Vice Chairperson |
| Record actual dispatch payments | Treasurer |
| Authorize reserve withdrawal | Active Chairperson or Vice Chairperson |
| Record reserve withdrawal | Treasurer |
| View financial records | Subject to the existing member and leadership access rules |

All privileged actions must record the responsible person and timestamp.

## 10. API workflow

The proposed API should support:

1. Preparing a rotation round.
2. Adding eligible active members.
3. Recording and reviewing rotation order.
4. Authorizing and starting the round.
5. Viewing rotation participants and positions.
6. Recording dispatch payments.
7. Recording multiple dispatch instalments.
8. Viewing dispatch balances and completion status.
9. Viewing rotation commitment balances.
10. Viewing group-fund transactions and available balances.
11. Recognizing eligible reserve balances after round completion.
12. Authorizing and recording reserve withdrawals.
13. Viewing historical financial activity.

Exact routes and request/response contracts will be finalized after the model design is approved.

## 11. Integrity and testing

The implementation must include:

- Database constraints for unique participant positions and membership entries.
- Transactional protection against duplicate dispatch payments.
- Row locking for concurrent financial operations.
- Idempotent financial posting.
- Prevention of dispatch payments exceeding available funds.
- Prevention of reserve recognition before round completion.
- Prevention of unauthorized reserve withdrawals.
- Prevention of double-counting credit-funded settlements.
- Audit trails for privileged actions.
- Tests for partial dispatches, completed dispatches, member exits, concurrent payments, reserve recognition and withdrawals.
- API documentation.

## 12. Historical records

Historical dispatches will be entered in a separate phase after the API is implemented.

The API must support controlled historical records without weakening ordinary transaction validation.

The two previously completed dispatches will not be invented or reconciled using assumed dates, recipients or balances.

## 13. Implementation phases

**Phase 1 – API implementation**

- Finalize and approve the domain model.
- Create migrations, models and constraints.
- Implement services and financial posting.
- Implement API endpoints and authorization.
- Add comprehensive tests.
- Update API documentation.

**Phase 2 – Historical data**

- Record the two previous dispatches.
- Enter verified recipients, dates and amounts.
- Reconcile existing contributions and outstanding commitments.
- Establish verified opening group-fund and reserve balances.

## 14. Approval requirement

This proposal must be reviewed and approved before implementation begins.

Any unresolved accounting treatment, historical reconciliation or governance rule must be discussed with the maintainer rather than assumed by the implementation.