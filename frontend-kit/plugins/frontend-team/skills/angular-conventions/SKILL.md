---
name: angular-conventions
description: Use when structuring, reviewing, or specifying Angular components, services, or state. Encodes standalone-vs-NgModule discipline, signals vs. RxJS, dependency injection, and current idiomatic patterns the angular pack must follow.
---

# Angular conventions

Authoritative baseline for how Angular code is written in the `angular` pack. Cite
`angular.dev` when a downstream artifact needs a source — see
`frontend-team:authoritative-references`.

## Components

- **Match the repo's existing convention** for standalone components vs. NgModule
  declarations, and for `*ngIf`/`*ngFor`/`*ngSwitch` vs. the newer `@if`/`@for`/`@switch`
  control-flow syntax. Angular has migrated through both; introducing the newer pattern into
  a codebase still on the older one is a convention change that needs an ADR, not something
  slipped into one feature's implementation.
- `@Input()`/`@Output()` decorators or the newer `input()`/`output()` signal-based functions
  — again, match what the repo already uses.
- One component, one responsibility; extract a service when logic is reused or when a
  component mixes rendering with business logic.

## Dependency injection

- Constructor injection or the `inject()` function — match the repo's existing convention;
  don't mix both styles within one feature.
- Services default to `providedIn: 'root'` unless the architecture specifies component-level
  scoping for a reason (e.g. per-instance state).

## State: signals vs. RxJS

- Angular supports both signals (16+) and the classic RxJS `Observable`/`BehaviorSubject` +
  `async` pipe pattern. Use whichever the architecture's ADR specifies for this feature —
  don't introduce signals into an RxJS-only codebase (or vice versa) without that being an
  explicit, reasoned architectural decision.
- Derive computed values with `computed()` (signals) or RxJS operators (`map`, `combineLatest`)
  rather than manually syncing state in a subscription callback.

## Subscriptions — always have a teardown

Prefer the `async` pipe in templates so Angular manages the subscription lifecycle. For a
manual `.subscribe()` in component code, always pair it with `takeUntilDestroyed()` (Angular
16+) or unsubscribe explicitly in `ngOnDestroy`. A subscription with no teardown is a memory
leak that compounds across navigations — this is the single most common Angular defect class.

## Change detection

`OnPush` is a targeted optimization for a component with an established re-render cost, not
a default applied to every component. Apply it where the architecture calls for it, and
where the component's inputs are used immutably (a mutated object won't trigger `OnPush`
re-checks).

## Templates and sanitization

- Prefer Angular's built-in sanitization (interpolation, property binding) over
  `[innerHTML]`.
- `DomSanitizer.bypassSecurityTrust*` methods are a deliberate escape hatch, not a
  convenience — use them only when the tech spec explicitly calls for it, with a stated
  reason, and never on unsanitized user-supplied content.

## Styling

Component-scoped CSS/SCSS (default `ViewEncapsulation.Emulated`) or the design system's
theming tokens (e.g. Angular Material theme) — match `02-design.md`'s tokens, never ad hoc
values.

## Testing

`TestBed`-based component and service tests; query the rendered template the way a user
would (role/label/text via the test harness API where available) rather than reaching into
component internals.

## Checklist

- [ ] Standalone-vs-NgModule and template control-flow syntax match the repo's existing
      convention.
- [ ] Every manual `.subscribe()` has a teardown (`takeUntilDestroyed()`, `async` pipe, or
      explicit `unsubscribe()`).
- [ ] `OnPush` is applied where justified, not by default.
- [ ] `DomSanitizer.bypassSecurityTrust*` is used only with a stated reason, never on raw
      user input.
- [ ] Styling uses the codebase's existing system and tokens.
