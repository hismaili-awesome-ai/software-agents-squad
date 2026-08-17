---
name: spring-boot-conventions
description: Use when structuring, reviewing, or specifying a Spring Boot application's layers, dependency injection, configuration, error handling, or DTO boundaries. Encodes the layering, package-by-feature, constructor-injection, and RFC 9457 error idioms the whole team must follow.
---

# Spring Boot conventions

Authoritative baseline for how a Spring Boot backend is structured in this workspace. Cite `docs.spring.io` when a downstream artifact needs a source (see the `spring-boot-team:authoritative-references` skill).

## Layering

Keep responsibilities in four layers; dependencies point inward only.

- **Controller** (`@RestController`) — HTTP boundary. Maps requests/responses to DTOs, validates input, delegates to a service. No business logic, no persistence.
- **Service** (`@Service`) — business rules and orchestration. Owns transaction boundaries (`@Transactional`). Works with domain objects; returns DTOs or domain objects, never `HttpServletRequest`/`ResponseEntity`.
- **Repository** (`@Repository` / Spring Data interface) — persistence only. No business rules.
- **Domain** — entities and value objects. Prefer behavior on the aggregate over anemic getters/setters where it clarifies intent (DDD).

A controller must not call a repository directly. A repository must not depend on a service.

## Package-by-feature

Group by capability, not by technical layer, so a feature is a cohesive, movable slice:

```
com.example.user
  UserController
  UserService
  UserRepository
  User                 (entity)
  dto/RegisterUserRequest, UserResponse
com.example.order
  ...
com.example.common     (cross-cutting: error handling, config)
```

Avoid top-level `controllers/`, `services/`, `repositories/` packages — they scatter one feature across the tree and invite cyclic dependencies.

## Dependency injection

- **Constructor injection only.** It makes dependencies explicit, supports `final` fields, and keeps components testable without a container.
- Do **not** use field injection (`@Autowired` on a field) — it hides dependencies and blocks immutability.
- A single constructor needs no `@Autowired` annotation; Spring injects it automatically.

```java
@Service
public class UserService {
    private final UserRepository users;
    private final PasswordEncoder encoder;

    public UserService(UserRepository users, PasswordEncoder encoder) {
        this.users = users;
        this.encoder = encoder;
    }
}
```

## Configuration and profiles

- Externalize configuration in `application.yml`; override per environment with profiles (`application-dev.yml`, `application-prod.yml`) activated via `spring.profiles.active`.
- Bind related properties to a typed `@ConfigurationProperties` class rather than scattering `@Value` reads.
- **Never hardcode secrets.** Read them from environment variables or a secrets manager (see the `spring-boot-team:spring-security` skill). Source control holds no credentials.

## Error handling with ProblemDetail (RFC 9457 / RFC 7807)

Centralize exception-to-response mapping in one `@RestControllerAdvice`. Return `ProblemDetail` (Spring Framework 6+) so error bodies follow the `application/problem+json` standard instead of ad-hoc maps.

```java
@RestControllerAdvice
class ApiExceptionHandler {

    @ExceptionHandler(EmailAlreadyUsedException.class)
    ProblemDetail handleEmailInUse(EmailAlreadyUsedException ex) {
        ProblemDetail pd = ProblemDetail.forStatusAndDetail(HttpStatus.CONFLICT, ex.getMessage());
        pd.setTitle("Email already registered");
        return pd;
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    ProblemDetail handleValidation(MethodArgumentNotValidException ex) {
        ProblemDetail pd = ProblemDetail.forStatus(HttpStatus.BAD_REQUEST);
        pd.setTitle("Validation failed");
        pd.setProperty("errors", ex.getBindingResult().getFieldErrors().stream()
            .map(e -> Map.of("field", e.getField(), "message", e.getDefaultMessage())).toList());
        return pd;
    }
}
```

Controllers throw domain/validation exceptions; they do not build error responses inline.

## DTO boundaries

- The web boundary speaks in **DTOs**, never entities. Exposing entities leaks the persistence model and enables mass-assignment.
- Model request/response DTOs as **records** — immutable, concise, value-semantics.
- Put Jakarta Bean Validation constraints on request records and trigger them with `@Valid` on the controller parameter.

```java
public record RegisterUserRequest(
    @Email @NotBlank String email,
    @NotBlank @Size(min = 12, max = 128) String password) {}

public record UserResponse(Long id, String email, Instant createdAt) {}
```

Map DTO ↔ entity in the service (or a dedicated mapper). The password field never appears in any response DTO.

## Checklist

- [ ] Controller has no business logic or persistence calls.
- [ ] All injection is constructor-based; fields are `final`.
- [ ] Feature lives in one package; no layer-first top-level packages.
- [ ] Errors flow through one `@RestControllerAdvice` returning `ProblemDetail`.
- [ ] Request/response types are records with validation; entities never cross the web boundary.
- [ ] No secret is hardcoded; config is profile-driven.
